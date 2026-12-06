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
