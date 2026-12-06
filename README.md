# Ollama Chat

A KDE Plasma 6 widget for chatting with a local [Ollama](https://ollama.com) model. It sits in the system tray and opens as a popup, like the Wi-Fi or volume menus.

- Replies stream in as they're written, with Markdown formatting
- Remembers the conversation, so follow-up questions work
- Stop button for long answers, and a button to start a new chat
- Optional global shortcut (for example Ctrl+Space)
- Uses your Plasma theme; no Python or extra services

## Requirements

- KDE Plasma 6
- Ollama running, with at least one model installed, for example:
  ```sh
  ollama pull qwen3:4b-instruct
  ```

## Set up with an AI assistant

If you use an AI agent that can run commands on your computer (for example Claude Code), paste this prompt. It handles everything: installing Ollama, choosing a model that suits your hardware, testing its speed, and adding the widget to your tray.

```text
Set up the Ollama Chat KDE Plasma widget on this computer by following
https://raw.githubusercontent.com/Satyam085/plasma-ollama-chat/main/AGENT_SETUP.md
step by step. Check my hardware first and recommend a model. Ask me before
anything that needs sudo, downloads more than 1 GB, or restarts the panel.
```

The full instructions it follows are in [AGENT_SETUP.md](AGENT_SETUP.md), including fixes for common problems such as slow replies or slow downloads.

## Install

**From the KDE Store:** right-click the panel → *Add or Manage Widgets* → *Get New Widgets* → *Download New Plasma Widgets*, then search for **Ollama Chat**.

**From source:**
```sh
git clone https://github.com/Satyam085/plasma-ollama-chat
cd plasma-ollama-chat
kpackagetool6 -t Plasma/Applet -i package
systemctl --user restart plasma-plasmashell   # so the system tray picks it up
```
To update later: `git pull && kpackagetool6 -t Plasma/Applet -u package`, then restart plasmashell again.

If the icon doesn't show up, right-click the system tray → *Configure System Tray* → *Entries* → **Ollama Chat** → *Always shown*.

## Use

- Click the tray icon to open the chat. Press **Enter** to send and **Shift+Enter** for a new line.
- **Keyboard shortcut:** right-click the icon → *Configure Ollama Chat* → *Keyboard Shortcuts*.
- **Settings:** right-click the icon → *Configure Ollama Chat* → *General*. You can set:
  - **Ollama server:** defaults to `http://localhost:11434`.
  - **Model:** *Automatic* uses the first model Ollama has installed.

Tip: instruct (non-thinking) models answer fastest. Thinking models work too, but take longer before the answer starts to appear.

## Build a .plasmoid file

```sh
cd package && zip -r ../ollama-chat.plasmoid . && cd ..
```

## License

MIT
