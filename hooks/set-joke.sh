#!/usr/bin/env bash
# set-joke.sh — fired on UserPromptSubmit
# Fetches a joke (online) or picks one from jokes.json (offline), sets terminal title bar.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JOKES_FILE="$SCRIPT_DIR/../jokes.json"

# --- helpers ---

set_title() {
  printf '\033]0;💭 %s\007' "$1"
}

pick_local_joke() {
  if command -v jq &>/dev/null; then
    count=$(jq 'length' "$JOKES_FILE")
    idx=$((RANDOM % count))
    setup=$(jq -r ".[$idx].setup" "$JOKES_FILE")
    punchline=$(jq -r ".[$idx].punchline" "$JOKES_FILE")
    echo "$setup $punchline"
  else
    python3 - "$JOKES_FILE" <<'EOF'
import json, sys, random
data = json.load(open(sys.argv[1]))
j = random.choice(data)
print(j["setup"] + " " + j["punchline"])
EOF
  fi
}

# --- main ---

# Try fetching from icanhazdadjoke.com (2s timeout, accepts JSON)
joke=""
if command -v curl &>/dev/null; then
  response=$(curl -sf --max-time 2 \
    -H "Accept: application/json" \
    "https://icanhazdadjoke.com/" 2>/dev/null || true)

  if [ -n "$response" ]; then
    if command -v jq &>/dev/null; then
      joke=$(echo "$response" | jq -r '.joke' 2>/dev/null || true)
    else
      joke=$(python3 -c "import json,sys; print(json.loads(sys.stdin.read())['joke'])" <<< "$response" 2>/dev/null || true)
    fi
  fi
fi

# Fall back to local list if online fetch failed
if [ -z "$joke" ] || [ "$joke" = "null" ]; then
  joke=$(pick_local_joke 2>/dev/null || true)
fi

# Set title (silently do nothing if no joke could be retrieved)
if [ -n "$joke" ]; then
  set_title "$joke"
fi
