# wait-jokes

A Claude Code plugin that shows a dev joke in your terminal title bar while Claude thinks — and clears it automatically when the response is ready.

## What it does

1. You send a message to Claude Code
2. Your terminal title bar shows: `💭 Why do programmers prefer dark mode? Light attracts bugs.`
3. Claude's response streams in the terminal as normal
4. Claude finishes → title bar clears

## Installation

```
/plugin install wait-jokes@<marketplace>
```

## Joke source

- **Online:** fetches a fresh joke from [icanhazdadjoke.com](https://icanhazdadjoke.com) (2s timeout)
- **Offline / slow connection:** picks randomly from 30 bundled dev jokes

## Requirements

- macOS Terminal, iTerm2, or any Linux terminal supporting xterm OSC title sequences
- `bash`, `curl` (for online jokes), `jq` or `python3` (for JSON parsing)

## License

MIT
