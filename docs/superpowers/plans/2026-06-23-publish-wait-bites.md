# Publish wait-bites Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Package the wait-bites plugin with marketplace metadata so anyone can install it from `github.com/ringtech/wait-bites` using two commands.

**Architecture:** Add three new files (`hooks/hooks.json`, `.factory-plugin/marketplace.json`, `LICENSE`) and update two existing ones (`.claude-plugin/plugin.json`, `README.md`). No code changes. Then push to a new public GitHub repo under the `ringtech` account.

**Tech Stack:** bash, JSON, GitHub, Claude Code plugin system

## Global Constraints

- Repo: `/Users/yaniv.moshe/dev/wait-bites`
- GitHub account: `ringtech` (email: `ringtech@gmail.com`)
- GitHub repo: `github.com/ringtech/wait-bites` (public)
- Plugin name: `wait-bites`, version: `1.0.0`
- Marketplace name: `ringtech`
- License: MIT
- No changes to any `.sh` files or `.json` data files

---

### Task 1: Add hooks/hooks.json

**Files:**
- Create: `hooks/hooks.json`

**Interfaces:**
- Produces: Auto-wired `UserPromptSubmit` → `set-bite.sh` and `Stop` → `clear-bite.sh` on plugin install

- [ ] **Step 1: Create hooks/hooks.json**

Create `/Users/yaniv.moshe/dev/wait-bites/hooks/hooks.json` with this exact content:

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

- [ ] **Step 2: Verify JSON is valid**

Run: `python3 -m json.tool hooks/hooks.json`
Expected: JSON prints cleanly with no errors.

- [ ] **Step 3: Commit**

```bash
git add hooks/hooks.json
git commit -m "feat: add hooks.json for plugin system auto-wiring"
```

---

### Task 2: Update .claude-plugin/plugin.json

**Files:**
- Modify: `.claude-plugin/plugin.json`

**Interfaces:**
- Consumes: nothing
- Produces: plugin manifest with `version`, `homepage`, and author `email` fields

- [ ] **Step 1: Verify current content**

Run: `cat .claude-plugin/plugin.json`
Expected output:
```json
{
  "name": "wait-bites",
  "description": "Shows a joke or fun fact while Claude is thinking. Clears automatically when the response is ready.",
  "author": {
    "name": "Yaniv Moshe"
  },
  "category": "productivity"
}
```

- [ ] **Step 2: Replace .claude-plugin/plugin.json**

Write the following content to `.claude-plugin/plugin.json`:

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

- [ ] **Step 3: Verify JSON is valid**

Run: `python3 -m json.tool .claude-plugin/plugin.json`
Expected: JSON prints cleanly with no errors.

- [ ] **Step 4: Commit**

```bash
git add .claude-plugin/plugin.json
git commit -m "feat: add version, homepage, and author email to plugin.json"
```

---

### Task 3: Add .factory-plugin/marketplace.json

**Files:**
- Create: `.factory-plugin/marketplace.json`

**Interfaces:**
- Produces: marketplace descriptor that makes this repo discoverable as the `ringtech` marketplace

- [ ] **Step 1: Create .factory-plugin directory and marketplace.json**

Create `/Users/yaniv.moshe/dev/wait-bites/.factory-plugin/marketplace.json` with this content:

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

- [ ] **Step 2: Verify JSON is valid**

Run: `python3 -m json.tool .factory-plugin/marketplace.json`
Expected: JSON prints cleanly with no errors.

- [ ] **Step 3: Commit**

```bash
git add .factory-plugin/marketplace.json
git commit -m "feat: add marketplace.json to make repo a self-hosted marketplace"
```

---

### Task 4: Add MIT LICENSE

**Files:**
- Create: `LICENSE`

**Interfaces:**
- Produces: MIT license file (required by claude-plugins-official for future submission)

- [ ] **Step 1: Create LICENSE file**

Create `/Users/yaniv.moshe/dev/wait-bites/LICENSE` with this content (replace `2026` with current year if different):

```
MIT License

Copyright (c) 2026 Yaniv Moshe

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

- [ ] **Step 2: Commit**

```bash
git add LICENSE
git commit -m "chore: add MIT license"
```

---

### Task 5: Update README.md with install instructions

**Files:**
- Modify: `README.md`

**Interfaces:**
- Consumes: marketplace name `ringtech` from Task 3
- Produces: README with a clear Installation section for friends using the ringtech marketplace

- [ ] **Step 1: Replace the Installation section**

The current README has:
```markdown
## Installation

\`\`\`
/plugin install wait-bites@<marketplace>
\`\`\`
```

Replace it with this block (the Installation section):

```
## Installation

    /plugin marketplace add ringtech/wait-bites
    /plugin install wait-bites@ringtech

To uninstall:

    /plugin uninstall wait-bites@ringtech
```

- [ ] **Step 2: Verify README looks correct**

Run: `cat README.md`
Confirm the Installation section now shows the two-command flow.

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "docs: update README with ringtech marketplace install instructions"
```

---

### Task 6: Push to GitHub

> **Note:** This task requires manual steps that cannot be automated — creating a GitHub account and repo must be done in a browser. The git push commands can be run in the terminal once the repo exists.

**Files:**
- No file changes

**Interfaces:**
- Consumes: all commits from Tasks 1–5
- Produces: public repo at `github.com/ringtech/wait-bites` with `main` branch and `v1.0.0` tag

- [ ] **Step 1: Create GitHub account (manual — browser)**

  1. Go to https://github.com/signup
  2. Use email `ringtech@gmail.com`
  3. Choose username `ringtech`
  4. Complete signup and verify email

- [ ] **Step 2: Create public repo (manual — browser)**

  1. Log in as `ringtech`
  2. Go to https://github.com/new
  3. Repository name: `wait-bites`
  4. Set to **Public**
  5. Do NOT initialize with README, .gitignore, or license (repo already has these)
  6. Click "Create repository"

- [ ] **Step 3: Add remote and push**

Run:
```bash
cd /Users/yaniv.moshe/dev/wait-bites
git remote add origin https://github.com/ringtech/wait-bites.git
git push -u origin main
```
Expected: branch `main` pushed, all commits visible on GitHub.

- [ ] **Step 4: Push the v1.0.0 tag**

Run:
```bash
git push origin v1.0.0
```
Expected: tag `v1.0.0` visible under Releases/Tags on GitHub.

- [ ] **Step 5: Verify the marketplace endpoint works**

Ask a friend (or test yourself with a second Claude Code install) to run:
```
/plugin marketplace add ringtech/wait-bites
/plugin install wait-bites@ringtech
```
Expected: plugin installs, jokes/facts appear on next prompt submission, box clears when Claude finishes.
