#!/usr/bin/env bash
# Regenerate the static example from the same shop embedded on the landing page.
set -euo pipefail
cd "$(dirname "$0")/.."
dest="$PWD/public/playground"
work=$(mktemp -d)
export AGENT_QA_SCENARIOS_DIR="$work/scenarios" AGENT_QA_RECORD_DIR="$work/record"
unset AGENT_BROWSER_CDP AGENT_BROWSER_PROFILE AGENT_BROWSER_AUTO_CONNECT
session="playground-$$"
cd "$work"
python3 -m http.server 4182 --bind 127.0.0.1 --directory "$dest" &
server=$!
trap 'kill "$server" 2>/dev/null || true; agent-browser --session "$session" close || true' EXIT
sleep 1
kill -0 "$server"
step() {
  agent-qa run-step "$1" "$2" --session "$session"
  agent-qa record-step "$1" "$2"
}
agent-qa start "Buy one bag of Morning Blend and verify the order" --session "$session"
step do '{"intent":"Open the store","verb":"goto","value":{"from":"literal","literal":"http://127.0.0.1:4182/shop.html"}}'
step do '{"intent":"Add one bag","verb":"click","on":{"role":"button","name":"Add to cart"}}'
step do '{"intent":"Submit the order","verb":"click","on":{"role":"button","name":"Checkout"}}'
step check '{"intent":"Verify the order","claim":{"subject":{"element":{"role":"status","name":"Order confirmed"}},"predicate":"isVisible"}}'
agent-qa flush
sid=$(cat "$AGENT_QA_RECORD_DIR/scenario.last")
agent-qa replay "$sid" --session "$session"
dir="$AGENT_QA_SCENARIOS_DIR/$sid"
run="$dir/replays/$(cat "$dir/replays/latest.txt")"
cp "$dir/scenario.json" "$dest/"
cp "$run/events.jsonl" "$dest/"
cp "$run/screenshots/s3.png" "$dest/confirmed.png"
