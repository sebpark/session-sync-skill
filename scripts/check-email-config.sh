#!/usr/bin/env bash
# Validates that Gmail credentials are configured in config.json

set -euo pipefail

CONFIG_FILE="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/session-sync/config.json"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "ERROR: config.json not found at $CONFIG_FILE" >&2
    exit 1
fi

# Check if jq is available
if ! command -v jq &> /dev/null; then
    echo "ERROR: jq is required but not installed" >&2
    exit 1
fi

# Read Gmail credentials from config
GMAIL_ADDRESS=$(jq -r '.gmail_address // "null"' "$CONFIG_FILE")
GMAIL_PASSWORD=$(jq -r '.gmail_app_password // "null"' "$CONFIG_FILE")

if [ -z "$GMAIL_ADDRESS" ] || [ "$GMAIL_ADDRESS" = "null" ]; then
    echo "ERROR: Gmail address not configured in config.json" >&2
    exit 1
fi

if [ -z "$GMAIL_PASSWORD" ] || [ "$GMAIL_PASSWORD" = "null" ]; then
    echo "ERROR: Gmail app password not configured in config.json" >&2
    exit 1
fi

echo "OK: Gmail credentials configured"
exit 0
