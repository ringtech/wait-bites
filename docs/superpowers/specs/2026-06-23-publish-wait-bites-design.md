# Design: Publish wait-bites to Claude Plugins Marketplace

**Date:** 2026-06-23
**Status:** Approved

## Goal

Package the `wait-bites` plugin for public distribution via a personal GitHub-hosted marketplace (`github.com/ringtech/wait-bites`), enabling friends to install and test it with two commands before submitting to `claude-plugins-official`.

## Context

`wait-bites` lives at `/Users/yaniv.moshe/dev/wait-bites`. It shows a random joke or fun fact in the terminal when Claude starts thinking (`UserPromptSubmit` hook) and clears it when Claude finishes (`Stop` hook). The shell scripts are complete and working; the plugin is currently installed locally as `wait-bites@local`. No code changes are needed — only packaging and infrastructure.

## Two-phase delivery

**Phase 1 — Friend testing (this spec)**
Publish to `github.com/ringtech/wait-bites` as a self-contained plugin + marketplace. Friends install with:
```
/plugin marketplace add ringtech/wait-bites
/plugin install wait-bites@ringtech
```

**Phase 2 — Official submission (future)**
After beta feedback, submit to `claude-plugins-official` via the plugin directory submission form, pointing at the same repo.

## Files to add / update

### `hooks/hooks.json` (new)
Declares hooks so the plugin system wires them automatically on install. Without this file, hooks must be configured manually — it is required for marketplace distribution.

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/set-bite.sh\"",
            "timeout": 10
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"${CLAUDE_PLUGIN_ROOT}/hooks/clear-bite.sh\"",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

### `.claude-plugin/plugin.json` (update)
Add `version`, `homepage`, and author email. The `hooks` key referencing `hooks/hooks.json` wires the hook declarations into the plugin manifest.

```json
{
  "name": "wait-bites",
  "version": "1.0.0",
  "description": "Shows a joke or fun fact while Claude is thinking. Clears automatically when the response is ready.",
  "author": {
    "name": "Yaniv Moshe",
    "email": "ringtech@gmail.com"
  },
  "category": "productivity",
  "homepage": "https://github.com/ringtech/wait-bites"
}
```

### `.factory-plugin/marketplace.json` (new)
Makes the plugin repo double as a single-plugin marketplace. The `source: "."` points at the repo root.

```json
{
  "name": "ringtech",
  "description": "Plugins by ringtech",
  "owner": { "name": "ringtech" },
  "plugins": [
    {
      "name": "wait-bites",
      "source": ".",
      "description": "Shows a joke or fun fact while Claude thinks. Clears when the response is ready."
    }
  ]
}
```

### `LICENSE` (new)
MIT license, required for marketplace submission.

### `README.md` (update)
Add install instructions for the ringtech marketplace:
```
/plugin marketplace add ringtech/wait-bites
/plugin install wait-bites@ringtech
```

## Repository setup (manual steps)

1. Create GitHub account `ringtech` with email `ringtech@gmail.com`
2. Create public repo `ringtech/wait-bites`
3. Push local repo: add remote, push `main` branch and `v1.0.0` tag

## What does NOT change

- `hooks/set-bite.sh` — no code changes
- `hooks/clear-bite.sh` — no code changes
- `hooks/config.sh` — no code changes
- `bites.json`, `facts.json` — no changes

## Success criteria

- A friend can install with the two commands above and see jokes/facts in their terminal
- The plugin clears correctly when Claude finishes responding
- README clearly explains display mode configuration (`terminal` vs `badge`)
