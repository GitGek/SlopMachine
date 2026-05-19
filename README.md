# 🎰 SlopMachine

> Every AI prompt is a gamble. Spin the SlopMachine.

A macOS menu bar app that turns your AI prompting habit into a slot machine. Every time you send a prompt to ChatGPT, Claude, Gemini, or Copilot — the machine spins. Hit a lucky combo and win a prize.

![SlopMachine demo](assets/demo.gif)

---

## How it works

1. You send a prompt to any AI chat
2. The Chrome extension detects it and triggers the tray app
3. The menu bar spins: `[ 4 2 7 ]`
4. Hit a lucky combo → you get a prize (meme GIF, rickroll, or a playable game)

---

## Prize Table

| Combo | Prize |
|-------|-------|
| 7 7 7 | 🎰 JACKPOT — Rickroll |
| 6 6 6 | 😈 Devil's Productivity |
| 0 6 7 | 🔢 Why Was 6 Afraid of 7? |
| 4 2 0 | 😎 Chill Mode |
| 0 0 0 | 💀 Zero Productivity |
| 4 0 4 | 🔍 Not Found |
| 0 0 7 | 🕵️ Bond. James Bond. |
| 0 6 9 | 👌 Nice. |
| 0 4 2 | 🌌 Answer to Everything |
| 1 1 1 | 🌠 Make a Wish |
| 9 1 1 | 🔥 This Is Fine |
| 3 3 3 | 😇 Half Evil |
| 8 8 8 | 💰 Maximum Luck |
| 3 6 0 | 🎯 No Scope |
| 5 5 5 | 🐍 Snake Attack |

Win odds: ~21% per prompt in normal mode. Enable **Demo Mode** (right-click → Demo Mode) for ~57% win rate — useful for recording demos.

---

## Requirements

- macOS 12+
- Node.js (for the WebSocket bridge)
- Swift (comes with Xcode Command Line Tools)
- Google Chrome

---

## Installation

### 1. Clone the repo

```bash
git clone https://github.com/GitGek/SlopMachine.git
cd SlopMachine
```

### 2. Install Node dependencies

```bash
npm install
```

### 3. Build the tray app

```bash
swiftc SlotTray/main.swift \
  -o SlotTray/SlotTray \
  -framework Cocoa \
  -framework Network \
  -framework WebKit \
  -framework AudioToolbox \
  -framework AVFoundation
```

### 4. Install the Chrome extension

1. Open Chrome and go to `chrome://extensions`
2. Enable **Developer mode** (top right toggle)
3. Click **Load unpacked**
4. Select the `extension/` folder from this repo

### 5. Run it

In two separate terminals:

```bash
# Terminal 1 — WebSocket bridge
node bridge.js

# Terminal 2 — Menu bar app
./SlotTray/SlotTray
```

You should see `[ - - - ]` appear in your macOS menu bar.

---

## Usage

- **Left-click** the tray icon → manual test spin
- **Right-click** → prize table, test combos, demo mode, quit
- Send any prompt on a supported AI site → auto spin

### Supported sites

- [chatgpt.com](https://chatgpt.com)
- [claude.ai](https://claude.ai) (including claude.ai/code)
- [gemini.google.com](https://gemini.google.com)
- [copilot.microsoft.com](https://copilot.microsoft.com)

---

## Optional: Claude Code desktop hook

If you use the Claude Code desktop app, add this to your `~/.claude/settings.json` to trigger spins when Claude uses tools:

```json
"PreToolUse": [
  {
    "matcher": "Bash|Edit|Write|Read",
    "hooks": [
      {
        "type": "command",
        "command": "bash /path/to/SlopMachine/slot-notify.sh",
        "timeout": 3
      }
    ]
  }
]
```

---

## License

MIT
