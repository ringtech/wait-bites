# Facts Feature Design

**Date:** 2026-06-17
**Status:** Approved

## Overview

Extend the wait-jokes plugin to also display random facts. On each prompt submit, the hook randomly picks joke or fact (50/50), fetches from a randomly chosen online provider (with local fallback), and renders with type-specific colors. Local files auto-refresh in the background from all providers when online.

## Providers

### Jokes
| Provider | URL | Response field |
|----------|-----|----------------|
| icanhazdadjoke.com | `https://icanhazdadjoke.com/` | `joke` (string) |
| Official Joke API | `https://official-joke-api.appspot.com/random_joke` | `setup` + `punchline` (concatenated) |

### Facts
| Provider | URL | Response field |
|----------|-----|----------------|
| Useless Facts | `https://uselessfacts.jsph.pl/api/v2/facts/random?language=en` | `text` |
| Cat Fact Ninja | `https://catfact.ninja/fact` | `fact` |

All providers are free and require no API keys.

## Runtime Flow

On each `UserPromptSubmit`:

1. Coin flip: `$((RANDOM % 2))` → `joke` or `fact`
2. If online: randomly pick one provider for the chosen type, fetch with 2s timeout
3. If fetch fails or offline: pick randomly from local `jokes.json` or `facts.json`
4. Display via `print_terminal` (terminal mode) or `set_badge` (badge mode)
5. Trigger background refresh if needed (see Auto-Refresh)

## Auto-Refresh

After display, check `.last_refresh` timestamp in the plugin directory. If missing or older than 24h, spawn a detached background process (`&` + `disown`) that:

1. Fetches N=20 entries from each provider (jokes: 20×2=40, facts: 20×2=40)
2. Normalizes all entries to plain strings
3. Merges with existing local file, deduplicates by exact text match
4. Caps at 100 entries per file (keeps newest)
5. Writes updated `jokes.json` and `facts.json`
6. Updates `.last_refresh` with current timestamp

The background process never blocks or affects the display step. Errors are silently swallowed.

## Display

`print_terminal` accepts a `type` argument (`joke` or `fact`):

| Type | Border + header color | Body color | Title |
|------|-----------------------|------------|-------|
| joke | Yellow (`\033[33m`) | Cyan (`\033[36m`) | `Joke` |
| fact | Cyan (`\033[36m`) | White (`\033[37m`) | `Fact` |

Badge mode: unchanged — facts and jokes both use the same badge escape sequence.

## File Structure

```
wait-jokes/
  hooks/
    set-joke.sh       # main hook — extended
    config.sh         # unchanged
    clear-joke.sh     # unchanged
  jokes.json          # local joke fallback (auto-refreshed)
  facts.json          # local fact fallback (new, auto-refreshed)
  .last_refresh       # timestamp file for refresh throttle
```

## Local File Formats

`jokes.json` — existing format, unchanged:
```json
[
  { "setup": "Why did...", "punchline": "Because..." }
]
```

`facts.json` — plain string array:
```json
[
  "A group of flamingos is called a flamboyance.",
  "Honey never spoils."
]
```

## Error Handling

- Any online fetch failure → silently fall back to local file
- Local file missing or empty → `exit 0` (no display, no crash)
- Background refresh errors → silently swallowed, `.last_refresh` not updated (retried next time)
- `set -euo pipefail` remains in effect for the main process only; background subshell uses `|| true` guards throughout

## Out of Scope

- Badge mode color differentiation (escape sequence doesn't support colors)
- Per-provider weighting
- Manual refresh command
