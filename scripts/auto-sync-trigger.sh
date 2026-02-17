#!/usr/bin/env bash
# Handles automatic syncing when triggered by Stop hook
# Runs silently (no user interaction) - exits if config incomplete

set -euo pipefail

SKILL_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/session-sync"
CONFIG_FILE="$SKILL_DIR/config.json"

# Exit silently if config doesn't exist
[ -f "$CONFIG_FILE" ] || exit 0

# Check if jq is available
command -v jq &> /dev/null || exit 0

# Read mode from config
MODE=$(jq -r '.mode // "manual"' "$CONFIG_FILE")

# Exit if not in auto mode
[ "$MODE" = "auto" ] || exit 0

# Read credentials and default email
GMAIL_ADDRESS=$(jq -r '.gmail_address // "null"' "$CONFIG_FILE")
GMAIL_PASSWORD=$(jq -r '.gmail_app_password // "null"' "$CONFIG_FILE")
DEFAULT_EMAIL=$(jq -r '.default_email // "null"' "$CONFIG_FILE")
INCLUDE_CHANGES=$(jq -r '.include_changes_default // false' "$CONFIG_FILE")

# Exit silently if credentials or email not configured
if [ "$GMAIL_ADDRESS" = "null" ] || [ "$GMAIL_PASSWORD" = "null" ] || [ "$DEFAULT_EMAIL" = "null" ]; then
    exit 0
fi

# Get working directory
WORKING_DIR=$(pwd)

# Create temp files
STATE_FILE=$(mktemp /tmp/session-sync-state-XXXXXX.md)
RESTORE_FILE=$(mktemp /tmp/session-sync-restore-XXXXXX.md)
FINAL_FILE=$(mktemp /tmp/session-sync-final-XXXXXX.md)

# Cleanup function
cleanup() {
    rm -f "$STATE_FILE" "$RESTORE_FILE" "$FINAL_FILE"
}
trap cleanup EXIT

# Capture state
"$SKILL_DIR/scripts/capture-state.sh" "$STATE_FILE" "$WORKING_DIR" "$INCLUDE_CHANGES" &> /dev/null || exit 0

# Format restore commands
"$SKILL_DIR/scripts/format-restore.py" "$STATE_FILE" > "$RESTORE_FILE" 2> /dev/null || exit 0

# Combine into final document
{
    cat "$RESTORE_FILE"
    echo ""
    echo "---"
    echo ""
    cat "$STATE_FILE"
} > "$FINAL_FILE"

# Send email
SUBJECT="Claude Code Session Sync - $(date '+%Y-%m-%d %H:%M')"
"$SKILL_DIR/scripts/send-email.py" "$GMAIL_ADDRESS" "$GMAIL_PASSWORD" "$DEFAULT_EMAIL" "$SUBJECT" "$FINAL_FILE" &> /dev/null || exit 0

# Update last sync time
CURRENT_TIME=$(date '+%Y-%m-%d %H:%M:%S')
jq --arg time "$CURRENT_TIME" '.last_sync_time = $time' "$CONFIG_FILE" > "$CONFIG_FILE.tmp" && mv "$CONFIG_FILE.tmp" "$CONFIG_FILE"

exit 0
