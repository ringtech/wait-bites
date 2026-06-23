# wait-bites

A Claude Code plugin that shows a random joke or fun fact while Claude thinks — and clears automatically when the response is ready.

## What it does

1. You send a message to Claude Code
2. A styled box appears in your terminal with a joke (yellow) or fact (cyan)
3. Claude's response streams in below
4. Claude finishes → box scrolls away

## Installation

    /plugin marketplace add ringtech/wait-bites
    /plugin install wait-bites@ringtech

To uninstall:

    /plugin uninstall wait-bites@ringtech

## Content sources

### Jokes
- **Online:** randomly picks from [icanhazdadjoke.com](https://icanhazdadjoke.com) or [official-joke-api.appspot.com](https://official-joke-api.appspot.com) (2s timeout)
- **Offline:** picks from bundled `bites.json`

### Facts
- **Online:** randomly picks from [uselessfacts.jsph.pl](https://uselessfacts.jsph.pl) or [catfact.ninja](https://catfact.ninja) (2s timeout)
- **Offline:** picks from bundled `facts.json`

Local files auto-refresh from all providers in the background every 24h.

## Configuration

The display mode is controlled by `hooks/config.sh`:

```sh
DISPLAY_MODE="terminal"  # default: inline ANSI box in terminal
# DISPLAY_MODE="badge"   # iTerm2 badge overlay (iTerm2 only)
```

- **`terminal`** (default) — draws a bordered joke/fact box directly in the terminal using ANSI colors. Works in any terminal.
- **`badge`** — shows the joke/fact as an iTerm2 tab badge. Requires iTerm2.

## Requirements

- macOS Terminal, iTerm2, or any Linux terminal supporting ANSI escape sequences
- `bash`, `curl` (for online content), `jq` or `python3` (for JSON parsing)

## License

MIT
