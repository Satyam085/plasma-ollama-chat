# Setting up Ollama Chat (instructions for AI agents)

This file is written for an AI agent that can run commands on the user's computer, such as Claude Code. It sets up Ollama, a local model suited to the hardware, and the Ollama Chat widget in the KDE Plasma system tray. Work through the steps in order, telling the user what you're doing as you go.

## Ground rules

- **sudo:** commands that need sudo need the user to type a password in a real terminal. Give the user the exact command to run themselves, and wait for them to confirm before continuing.
- **Ask first** before any download over about 1 GB, and before restarting the Plasma panel (it disappears for a few seconds).
- **Plasma's config files:** back up `~/.config/plasma-org.kde.plasma.desktop-appletsrc` before editing it. Only edit it while plasmashell is stopped, because a running plasmashell overwrites the file.
- **Downloads:** verify downloaded Ollama archives against the release's `sha256sum.txt`.
- **Report measured numbers, not estimates.** For example, give the actual tokens per second from step 4.
- Tools used below: `curl`, `jq`, `zstd` (for `.tar.zst`), `kpackagetool6`, `kwriteconfig6`.

## 1. Check the system

```sh
plasmashell --version                     # must be 6.x
lscpu | grep -E 'Model name|^CPU\(s\)'
free -h
lspci | grep -iE 'vga|3d|display'
nvidia-smi --query-gpu=name,memory.total --format=csv 2>/dev/null
```

If Plasma isn't 6.x, stop: the widget needs Plasma 6.

## 2. Ollama

Check whether Ollama is already installed and running: `curl -s localhost:11434/api/version`. If it answers, go to step 3.

**Install with the official script** (needs sudo, so the user runs it). It installs into `/usr/local` and sets up a system service:

```sh
curl -fsSL https://ollama.com/install.sh | sh
```

Two things to know about the script:
- It also downloads a ~1 GB AMD ROCm bundle whenever it detects any AMD GPU, including old ones that ROCm doesn't support.
- It downloads from GitHub, which can be very slow on some connections.

**Install without sudo** (as a user service):

```sh
cd /tmp
curl -fLO https://github.com/ollama/ollama/releases/latest/download/ollama-linux-amd64.tar.zst
curl -fLO https://github.com/ollama/ollama/releases/latest/download/sha256sum.txt
grep 'ollama-linux-amd64.tar.zst$' sha256sum.txt | sha256sum -c -   # must print OK
# Leave out the cuda exclude if the PC has an NVIDIA GPU:
tar --zstd -xf ollama-linux-amd64.tar.zst -C ~/.local --exclude='lib/ollama/cuda*' --exclude='lib/ollama/mlx*'
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/ollama.service <<'EOF'
[Unit]
Description=Ollama

[Service]
ExecStart=%h/.local/bin/ollama serve
Restart=on-failure

[Install]
WantedBy=default.target
EOF
systemctl --user daemon-reload && systemctl --user enable --now ollama
```

**If GitHub downloads are slow:** the SourceForge mirror at https://sourceforge.net/projects/ollama.mirror/files/ is often much faster, and `aria2c -x16 <url>` helps too. Always check the file against GitHub's `sha256sum.txt`.

**Check the install isn't broken:** the CPU libraries must sit next to the binary. Use the prefix that matches the install method (`/usr/local` for the script, `~/.local` for the user install):

```sh
ls <prefix>/lib/ollama | grep libggml-cpu     # must list several libggml-cpu-*.so files
```

If they're missing, Ollama still works, but in a fallback mode that is about 10× slower.

## 3. Pick a model

Rule of thumb: on a computer without a usable GPU, pick a model no bigger than half the free RAM. With a GPU, pick one that fits in its memory (VRAM).

| Hardware | Model | Download |
|---|---|---|
| Older or low-power CPU, 8 GB RAM | `llama3.2:3b` or `gemma3:1b` | 2.0 / 0.8 GB |
| CPU only, 16 GB RAM | `qwen3:4b-instruct` | 2.5 GB |
| GPU with ≥ 8 GB VRAM, or 32 GB RAM | `gemma3:12b` | 8.1 GB |

**Avoid plain `qwen3:<size>` tags.** For example, `qwen3:4b` downloads a version that always "thinks" before answering and ignores `think:false`, so even short replies can take minutes on a CPU. Use the `-instruct` tags, or model families without thinking (gemma3, llama3.2). Browse others at https://ollama.com/library.

```sh
ollama pull <model>
```

## 4. Measure the speed

```sh
curl -s localhost:11434/api/generate \
  -d '{"model":"<model>","prompt":"Write one sentence about tractors.","stream":false}' \
  | jq '{response, tokens_per_sec: (.eval_count / (.eval_duration / 1e9))}'
```

Typical speeds: about 5–10 tokens/s for a 4B model on a laptop CPU, and 30 or more on a decent GPU. If a 4B model gets under 2 tokens/s, check these causes in order:

1. **CPU libraries are missing** (see the check at the end of step 2).
2. **It's a thinking model:** `eval_count` is far larger than the visible response. Switch models (step 3).
3. **A weak GPU is slowing things down.** Check the log for `offloaded N/M layers`:
   ```sh
   journalctl -u ollama          # system service
   journalctl --user -u ollama   # user service
   ```
   If only some layers fit on a small (2–4 GB) GPU, running on the CPU alone can be faster. Compare by adding `"options":{"num_gpu":0}` to the request above. If that's faster, turn the GPU off for the service by adding the matching line under `[Service]`. Use `sudo systemctl edit ollama` for the system service, or edit the user service file:
   - Vulkan: `Environment=OLLAMA_VULKAN=0`
   - NVIDIA: `Environment=CUDA_VISIBLE_DEVICES=-1`
   - AMD ROCm: `Environment=ROCR_VISIBLE_DEVICES=-1`

   Then restart the service.

## 5. Install the widget

```sh
curl -fL https://github.com/Satyam085/plasma-ollama-chat/releases/latest/download/ollama-chat.plasmoid -o /tmp/ollama-chat.plasmoid
kpackagetool6 -t Plasma/Applet -i /tmp/ollama-chat.plasmoid      # -u instead of -i to upgrade
```

Tell the user, then restart the panel so the system tray picks up the widget:

```sh
systemctl --user restart plasma-plasmashell.service
```

Verify both of these:

```sh
grep -n 'plugin=io.github.satyam085.ollamachat' ~/.config/plasma-org.kde.plasma.desktop-appletsrc   # must find it
journalctl --user --since "-3min" | grep -i ollamachat                                              # must show no errors
```

If the icon doesn't appear in the tray, have the user right-click the tray → *Configure System Tray* → *Entries* → **Ollama Chat** → *Always shown*.

## 6. Choose the model in the widget

With **Automatic** (the default), the widget uses the first model Ollama lists. If more than one model is installed, have the user pick the one from step 3: right-click the icon → *Configure Ollama Chat* → *Model*.

## 7. Keyboard shortcut (optional)

Ask the user which key they want, and check it isn't already taken: `grep -i '<key>' ~/.config/kglobalshortcutsrc`. Ctrl+Space is also autocomplete in VS Code and JetBrains editors, and switches input method on some setups.

**Easiest:** the user sets it themselves: right-click the icon → *Configure Ollama Chat* → *Keyboard Shortcuts*.

**Or set it for them:**

```sh
A=~/.config/plasma-org.kde.plasma.desktop-appletsrc
cp "$A" "$A.bak"
grep -n -B3 'plugin=io.github.satyam085.ollamachat' "$A"
# The section header above the match gives the group path. For example,
# [Containments][2][Applets][7][Applets][32] becomes:
#   --group Containments --group 2 --group Applets --group 7 --group Applets --group 32
systemctl --user stop plasma-plasmashell.service
kwriteconfig6 --file plasma-org.kde.plasma.desktop-appletsrc \
  --group Containments --group 2 --group Applets --group 7 --group Applets --group 32 \
  --group Shortcuts --key global "Ctrl+Space"
systemctl --user start plasma-plasmashell.service
grep 'Ollama Chat' ~/.config/kglobalshortcutsrc    # should show the key
```

## 8. Finish

Tell the user:
- which model is installed, and its **measured** speed;
- how to open the chat (tray icon, plus the shortcut if one was set);
- that settings are under right-click → *Configure Ollama Chat*.

## Uninstall

```sh
kpackagetool6 -t Plasma/Applet -r io.github.satyam085.ollamachat
systemctl --user restart plasma-plasmashell.service
```
