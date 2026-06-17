# Facts Feature Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend the wait-jokes plugin to randomly display either a joke or a fact on each prompt submit, with type-specific colors, multiple online providers, and auto-refreshing local fallback files.

**Architecture:** `set-joke.sh` is the single entry point. It coin-flips joke/fact, randomly picks an online provider, fetches with 2s timeout, falls back to local file on failure, displays via `print_terminal` (type-aware colors), then triggers a detached background refresh if the local files are stale (>24h). A new `facts.json` is added as the local fallback for facts.

**Tech Stack:** bash, curl, jq (with python3 fallback), standard POSIX utilities.

## Global Constraints

- bash `set -euo pipefail` in the main process; background subshell uses `|| true` guards throughout
- All curl fetches: `--max-time 2`, `-sf`, silent failures via `|| true`
- No API keys required for any provider
- `facts.json` format: plain JSON array of strings
- `jokes.json` format: unchanged — array of `{"setup": "...", "punchline": "..."}` objects
- `.last_refresh` lives at plugin root (same directory as `jokes.json`)
- Auto-refresh fetches N=20 per provider, caps local files at 100 entries each
- badge mode display unchanged (no color differentiation)

---

### Task 1: Add `facts.json` with seed data

**Files:**
- Create: `facts.json`

**Interfaces:**
- Produces: `facts.json` — JSON array of plain strings, consumed by Task 2's `pick_local_fact`

- [ ] **Step 1: Create `facts.json` with 20 seed facts**

```json
[
  "Honey never spoils — archaeologists have found 3,000-year-old honey in Egyptian tombs that was still edible.",
  "A group of flamingos is called a flamboyance.",
  "Octopuses have three hearts and blue blood.",
  "The shortest war in history was between Britain and Zanzibar in 1896 — it lasted 38 minutes.",
  "A day on Venus is longer than a year on Venus.",
  "Bananas are berries, but strawberries are not.",
  "The human nose can detect over 1 trillion different scents.",
  "There are more possible iterations of a game of chess than there are atoms in the observable universe.",
  "A group of crows is called a murder.",
  "Cleopatra lived closer in time to the Moon landing than to the construction of the Great Pyramid.",
  "The average person walks about 100,000 miles in their lifetime — roughly four times around the Earth.",
  "Sharks are older than trees — they've existed for around 450 million years.",
  "The dot over a lowercase 'i' is called a tittle.",
  "Wombat poop is cube-shaped.",
  "A bolt of lightning is five times hotter than the surface of the sun.",
  "Cows have best friends and get stressed when separated from them.",
  "The fingerprints of a koala are so similar to humans that they've been mistaken at crime scenes.",
  "It rains diamonds on Neptune and Uranus.",
  "A group of owls is called a parliament.",
  "Oxford University is older than the Aztec Empire."
]
```

- [ ] **Step 2: Verify valid JSON**

Run: `jq 'length' facts.json`
Expected output: `20`

- [ ] **Step 3: Commit**

```bash
git add facts.json
git commit -m "feat: add facts.json with 20 seed facts"
```

---

### Task 2: Add fact-fetching functions to `set-joke.sh`

**Files:**
- Modify: `hooks/set-joke.sh`

**Interfaces:**
- Consumes: `facts.json` at `$SCRIPT_DIR/../facts.json`
- Produces:
  - `fetch_online_fact` — prints a fact string to stdout, exits non-zero on failure
  - `pick_local_fact` — prints a fact string to stdout, exits non-zero on failure
  - `fetch_online_joke` — refactored version of existing joke fetch, prints joke string to stdout

- [ ] **Step 1: Refactor existing joke fetch into a function and add fact fetch functions**

Replace the entire `# --- main ---` section and add two new functions. The full updated `hooks/set-joke.sh` after this task:

```bash
#!/usr/bin/env bash
# set-joke.sh — fired on UserPromptSubmit
# Randomly displays a joke or fact (50/50).
# Fetches from a random online provider with local fallback.
# Display mode is controlled by config.sh (terminal or badge).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JOKES_FILE="$SCRIPT_DIR/../jokes.json"
FACTS_FILE="$SCRIPT_DIR/../facts.json"

# shellcheck source=config.sh
source "$SCRIPT_DIR/config.sh"

# --- helpers ---

find_controlling_tty() {
  local pid=$$
  while [ "$pid" -gt 1 ]; do
    local tty_name
    tty_name=$(ps -p "$pid" -o tty= 2>/dev/null | tr -d ' ')
    if [ -n "$tty_name" ] && [ "$tty_name" != "??" ] && [ "$tty_name" != "?" ]; then
      echo "/dev/$tty_name"
      return 0
    fi
    pid=$(ps -p "$pid" -o ppid= 2>/dev/null | tr -d ' ')
  done
  return 1
}

set_badge() {
  local tty_dev encoded
  tty_dev=$(find_controlling_tty) || return 1
  [ -w "$tty_dev" ] || return 1
  encoded=$(printf '💭 %s' "$1" | base64)
  printf '\e]1337;SetBadgeFormat=%s\a' "$encoded" > "$tty_dev"
}

print_terminal() {
  local text="$1"
  local type="$2"  # "joke" or "fact"
  local tty_dev
  tty_dev=$(find_controlling_tty) || return 1
  [ -w "$tty_dev" ] || return 1

  local BOLD='\033[1m'
  local YELLOW='\033[33m'
  local CYAN='\033[36m'
  local WHITE='\033[37m'
  local RESET='\033[0m'

  local border_color body_color title
  if [ "$type" = "fact" ]; then
    border_color="$CYAN"
    body_color="$WHITE"
    title="Fact"
  else
    border_color="$YELLOW"
    body_color="$CYAN"
    title="Joke"
  fi

  local width=50
  local border
  border=$(printf '─%.0s' $(seq 1 $width))

  {
    printf "\n${BOLD}${border_color}  ╭${border}╮${RESET}\n"
    printf "${BOLD}${border_color}  │  ${title}$(printf '%*s' $((width - ${#title} + 2)) '')│${RESET}\n"
    printf "${BOLD}${border_color}  │$(printf '%*s' $((width + 2)) '')│${RESET}\n"

    local max_chars=$((width - 2))
    echo "$text" | fold -s -w "$max_chars" | while IFS= read -r line; do
      local padding=$((width - ${#line}))
      printf "${body_color}  │  ${line}$(printf '%*s' $((padding - 2)) '')│${RESET}\n"
    done

    printf "${BOLD}${border_color}  ╰${border}╯${RESET}\n\n"
  } > "$tty_dev"
}

fetch_online_joke() {
  [ -z "$(command -v curl 2>/dev/null)" ] && return 1
  local provider=$(( RANDOM % 2 ))
  local response joke
  if [ "$provider" -eq 0 ]; then
    response=$(curl -sf --max-time 2 \
      -H "Accept: application/json" \
      "https://icanhazdadjoke.com/" 2>/dev/null) || return 1
    if command -v jq &>/dev/null; then
      joke=$(echo "$response" | jq -r '.joke' 2>/dev/null) || return 1
    else
      joke=$(python3 -c "import json,sys; print(json.loads(sys.stdin.read())['joke'])" <<< "$response" 2>/dev/null) || return 1
    fi
  else
    response=$(curl -sf --max-time 2 \
      "https://official-joke-api.appspot.com/random_joke" 2>/dev/null) || return 1
    if command -v jq &>/dev/null; then
      local setup punchline
      setup=$(echo "$response" | jq -r '.setup' 2>/dev/null) || return 1
      punchline=$(echo "$response" | jq -r '.punchline' 2>/dev/null) || return 1
      joke="$setup $punchline"
    else
      joke=$(python3 -c "import json,sys; d=json.loads(sys.stdin.read()); print(d['setup']+' '+d['punchline'])" <<< "$response" 2>/dev/null) || return 1
    fi
  fi
  [ -z "$joke" ] || [ "$joke" = "null" ] && return 1
  echo "$joke"
}

fetch_online_fact() {
  [ -z "$(command -v curl 2>/dev/null)" ] && return 1
  local provider=$(( RANDOM % 2 ))
  local response fact
  if [ "$provider" -eq 0 ]; then
    response=$(curl -sf --max-time 2 \
      "https://uselessfacts.jsph.pl/api/v2/facts/random?language=en" 2>/dev/null) || return 1
    if command -v jq &>/dev/null; then
      fact=$(echo "$response" | jq -r '.text' 2>/dev/null) || return 1
    else
      fact=$(python3 -c "import json,sys; print(json.loads(sys.stdin.read())['text'])" <<< "$response" 2>/dev/null) || return 1
    fi
  else
    response=$(curl -sf --max-time 2 \
      "https://catfact.ninja/fact" 2>/dev/null) || return 1
    if command -v jq &>/dev/null; then
      fact=$(echo "$response" | jq -r '.fact' 2>/dev/null) || return 1
    else
      fact=$(python3 -c "import json,sys; print(json.loads(sys.stdin.read())['fact'])" <<< "$response" 2>/dev/null) || return 1
    fi
  fi
  [ -z "$fact" ] || [ "$fact" = "null" ] && return 1
  echo "$fact"
}

pick_local_joke() {
  [ -f "$JOKES_FILE" ] || return 1
  if command -v jq &>/dev/null; then
    local count idx setup punchline
    count=$(jq 'length' "$JOKES_FILE") || return 1
    [ "$count" -eq 0 ] && return 1
    idx=$((RANDOM % count))
    setup=$(jq -r ".[$idx].setup" "$JOKES_FILE") || return 1
    punchline=$(jq -r ".[$idx].punchline" "$JOKES_FILE") || return 1
    echo "$setup $punchline"
  else
    python3 - "$JOKES_FILE" <<'EOF'
import json, sys, random
data = json.load(open(sys.argv[1]))
if not data: sys.exit(1)
j = random.choice(data)
print(j["setup"] + " " + j["punchline"])
EOF
  fi
}

pick_local_fact() {
  [ -f "$FACTS_FILE" ] || return 1
  if command -v jq &>/dev/null; then
    local count idx
    count=$(jq 'length' "$FACTS_FILE") || return 1
    [ "$count" -eq 0 ] && return 1
    idx=$((RANDOM % count))
    jq -r ".[$idx]" "$FACTS_FILE") || return 1
  else
    python3 - "$FACTS_FILE" <<'EOF'
import json, sys, random
data = json.load(open(sys.argv[1]))
if not data: sys.exit(1)
print(random.choice(data))
EOF
  fi
}

# --- main ---

# 50/50 coin flip: joke or fact
type="joke"
[ $(( RANDOM % 2 )) -eq 0 ] && type="fact"

content=""
if [ "$type" = "joke" ]; then
  content=$(fetch_online_joke 2>/dev/null || true)
  if [ -z "$content" ]; then
    content=$(pick_local_joke 2>/dev/null || true)
  fi
else
  content=$(fetch_online_fact 2>/dev/null || true)
  if [ -z "$content" ]; then
    content=$(pick_local_fact 2>/dev/null || true)
  fi
fi

[ -z "$content" ] && exit 0

if [ "${DISPLAY_MODE:-terminal}" = "badge" ]; then
  set_badge "$content"
else
  print_terminal "$content" "$type"
fi
```

- [ ] **Step 2: Test joke display**

Run: `bash hooks/set-joke.sh`
Expected: a styled box with either "Joke" (yellow border) or "Fact" (cyan border) appears in terminal. Run a few times to see both types.

- [ ] **Step 3: Commit**

```bash
git add hooks/set-joke.sh
git commit -m "feat: add fact fetching and type-aware display colors"
```

---

### Task 3: Auto-refresh background process

**Files:**
- Modify: `hooks/set-joke.sh` — append refresh logic after the display call

**Interfaces:**
- Consumes: `.last_refresh` at `$SCRIPT_DIR/../.last_refresh`, `jokes.json`, `facts.json`
- Produces: updated `jokes.json`, `facts.json`, `.last_refresh`

- [ ] **Step 1: Append the auto-refresh block to `set-joke.sh` after the display section**

Add this to the very end of `hooks/set-joke.sh`, replacing nothing — append after `fi` (the last line):

```bash

# --- auto-refresh ---

LAST_REFRESH_FILE="$SCRIPT_DIR/../.last_refresh"
NOW=$(date +%s)
LAST=0
[ -f "$LAST_REFRESH_FILE" ] && LAST=$(cat "$LAST_REFRESH_FILE" 2>/dev/null || echo 0)
AGE=$(( NOW - LAST ))

if [ "$AGE" -gt 86400 ]; then
  (
    # Fetch N entries from a provider, print one per line
    _fetch_jokes_provider() {
      local n="$1" provider="$2" out="" i=0
      while [ $i -lt "$n" ]; do
        local item
        item=$(
          if [ "$provider" -eq 0 ]; then
            local r
            r=$(curl -sf --max-time 2 -H "Accept: application/json" "https://icanhazdadjoke.com/" 2>/dev/null) || true
            [ -n "$r" ] && echo "$r" | jq -r '.joke' 2>/dev/null || true
          else
            local r
            r=$(curl -sf --max-time 2 "https://official-joke-api.appspot.com/random_joke" 2>/dev/null) || true
            [ -n "$r" ] && echo "$r" | jq -r '"\(.setup) \(.punchline)"' 2>/dev/null || true
          fi
        ) || true
        [ -n "$item" ] && [ "$item" != "null" ] && out="$out
$item"
        i=$(( i + 1 ))
      done
      echo "$out"
    }

    _fetch_facts_provider() {
      local n="$1" provider="$2" out="" i=0
      while [ $i -lt "$n" ]; do
        local item
        item=$(
          if [ "$provider" -eq 0 ]; then
            local r
            r=$(curl -sf --max-time 2 "https://uselessfacts.jsph.pl/api/v2/facts/random?language=en" 2>/dev/null) || true
            [ -n "$r" ] && echo "$r" | jq -r '.text' 2>/dev/null || true
          else
            local r
            r=$(curl -sf --max-time 2 "https://catfact.ninja/fact" 2>/dev/null) || true
            [ -n "$r" ] && echo "$r" | jq -r '.fact' 2>/dev/null || true
          fi
        ) || true
        [ -n "$item" ] && [ "$item" != "null" ] && out="$out
$item"
        i=$(( i + 1 ))
      done
      echo "$out"
    }

    # Refresh jokes.json
    new_jokes=""
    new_jokes="$new_jokes
$(_fetch_jokes_provider 20 0 || true)
$(_fetch_jokes_provider 20 1 || true)"

    if [ -n "$(echo "$new_jokes" | tr -d '[:space:]')" ] && command -v jq &>/dev/null; then
      existing="[]"
      [ -f "$JOKES_FILE" ] && existing=$(cat "$JOKES_FILE" 2>/dev/null || echo "[]")
      python3 - "$JOKES_FILE" "$existing" <<PYEOF
import json, sys

existing = json.loads(sys.argv[2]) if sys.argv[2] else []
new_lines = """$new_jokes""".strip().splitlines()
new_entries = [{"setup": l, "punchline": ""} for l in new_lines if l.strip()]

seen = set()
merged = []
for e in new_entries + existing:
    key = e.get("setup","") + e.get("punchline","")
    if key and key not in seen:
        seen.add(key)
        merged.append(e)

merged = merged[:100]
with open(sys.argv[1], "w") as f:
    json.dump(merged, f, indent=2)
PYEOF
    fi

    # Refresh facts.json
    new_facts=""
    new_facts="$new_facts
$(_fetch_facts_provider 20 0 || true)
$(_fetch_facts_provider 20 1 || true)"

    if [ -n "$(echo "$new_facts" | tr -d '[:space:]')" ]; then
      python3 - "$FACTS_FILE" <<PYEOF
import json, sys

try:
    existing = json.load(open(sys.argv[1]))
except Exception:
    existing = []

new_lines = """$new_facts""".strip().splitlines()
new_entries = [l.strip() for l in new_lines if l.strip()]

seen = set()
merged = []
for e in new_entries + existing:
    if e and e not in seen:
        seen.add(e)
        merged.append(e)

merged = merged[:100]
with open(sys.argv[1], "w") as f:
    json.dump(merged, f, indent=2)
PYEOF
    fi

    date +%s > "$LAST_REFRESH_FILE"
  ) &>/dev/null &
  disown 2>/dev/null || true
fi
```

- [ ] **Step 2: Trigger a refresh manually to verify it works**

Force a refresh by removing `.last_refresh`, then run the hook and wait ~10 seconds:

```bash
rm -f .last_refresh
bash hooks/set-joke.sh
sleep 10
jq 'length' facts.json
jq 'length' jokes.json
cat .last_refresh
```

Expected: `facts.json` has more entries than 20, `jokes.json` has more entries than before, `.last_refresh` contains a Unix timestamp.

- [ ] **Step 3: Verify refresh is skipped when `.last_refresh` is fresh**

```bash
bash hooks/set-joke.sh
# .last_refresh timestamp should not change (within same second)
cat .last_refresh
```

Expected: timestamp unchanged (refresh skipped because AGE < 86400).

- [ ] **Step 4: Commit**

```bash
git add hooks/set-joke.sh .last_refresh
git commit -m "feat: auto-refresh local jokes and facts from all providers every 24h"
```

---

### Task 4: Commit remaining working-tree changes

**Files:**
- Modify: `hooks/clear-joke.sh`, `hooks/config.sh`, `.claude-plugin/plugin.json` (already modified, uncommitted)

- [ ] **Step 1: Check what's uncommitted**

```bash
git status
git diff --stat
```

- [ ] **Step 2: Stage and commit all remaining changes**

```bash
git add hooks/clear-joke.sh hooks/config.sh .claude-plugin/plugin.json
git commit -m "chore: commit pending hook and plugin config changes"
```

---

## Self-Review

- **Spec coverage:** ✓ 50/50 flip, ✓ multiple providers per type, ✓ random provider selection, ✓ local fallback, ✓ type-aware colors (yellow/cyan jokes, cyan/white facts), ✓ Joke/Fact title, ✓ auto-refresh from all providers, ✓ 24h throttle, ✓ cap at 100, ✓ badge mode unchanged
- **Placeholders:** none
- **Type consistency:** `fetch_online_joke`, `fetch_online_fact`, `pick_local_joke`, `pick_local_fact` all print to stdout and return non-zero on failure — consistent across tasks 2 and 3
