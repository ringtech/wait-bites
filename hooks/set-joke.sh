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
  local provider
  provider=$(( RANDOM % 2 ))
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
  { [ -z "$joke" ] || [ "$joke" = "null" ]; } && return 1
  echo "$joke"
}

fetch_online_fact() {
  [ -z "$(command -v curl 2>/dev/null)" ] && return 1
  local provider
  provider=$(( RANDOM % 2 ))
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
  { [ -z "$fact" ] || [ "$fact" = "null" ]; } && return 1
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
    jq -r ".[$idx]" "$FACTS_FILE" || return 1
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

# --- auto-refresh ---

LAST_REFRESH_FILE="$SCRIPT_DIR/../.last_refresh"
NOW=$(date +%s)
LAST=0
[ -f "$LAST_REFRESH_FILE" ] && LAST=$(cat "$LAST_REFRESH_FILE" 2>/dev/null || echo 0)
AGE=$(( NOW - LAST ))

if [ "$AGE" -gt 86400 ]; then
  (
    set +euo pipefail
    _refresh_ok=0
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
      _tmp_jokes=$(mktemp)
      printf '%s' "$new_jokes" > "$_tmp_jokes"
      python3 - "$JOKES_FILE" "$_tmp_jokes" <<'PYEOF'
import json, sys

try:
    existing = json.load(open(sys.argv[1]))
except Exception:
    existing = []

new_lines = open(sys.argv[2]).read().strip().splitlines()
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
      rm -f "$_tmp_jokes"
      _refresh_ok=1
    fi

    # Refresh facts.json
    new_facts=""
    new_facts="$new_facts
$(_fetch_facts_provider 20 0 || true)
$(_fetch_facts_provider 20 1 || true)"

    if [ -n "$(echo "$new_facts" | tr -d '[:space:]')" ]; then
      _tmp_facts=$(mktemp)
      printf '%s' "$new_facts" > "$_tmp_facts"
      python3 - "$FACTS_FILE" "$_tmp_facts" <<'PYEOF'
import json, sys

try:
    existing = json.load(open(sys.argv[1]))
except Exception:
    existing = []

new_lines = open(sys.argv[2]).read().strip().splitlines()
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
      rm -f "$_tmp_facts"
      _refresh_ok=1
    fi

    [ "${_refresh_ok:-0}" = "1" ] && date +%s > "$LAST_REFRESH_FILE"
  ) &>/dev/null &
  disown 2>/dev/null || true
fi
