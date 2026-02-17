#!/usr/bin/env bash
# Session-Sync Skill Installer for Claude Code
# One-line install: curl -fsSL https://raw.githubusercontent.com/sebpark/session-sync-skill/main/install.sh | bash

set -e

echo "🔄 Installing session-sync skill for Claude Code..."
echo ""

# Determine skill directory
SKILL_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/session-sync"

# Create directory structure
echo "📁 Creating directory structure..."
mkdir -p "$SKILL_DIR"/{scripts,templates}

# Determine base URL (use REPO_URL env var if set, otherwise use GitHub)
BASE_URL="${REPO_URL:-https://raw.githubusercontent.com/sebpark/session-sync-skill/main}"

echo "📥 Downloading skill files..."

# Download main skill file
curl -fsSL "$BASE_URL/SKILL.md" -o "$SKILL_DIR/SKILL.md"

# Download scripts
curl -fsSL "$BASE_URL/scripts/capture-state.sh" -o "$SKILL_DIR/scripts/capture-state.sh"
curl -fsSL "$BASE_URL/scripts/format-restore.py" -o "$SKILL_DIR/scripts/format-restore.py"
curl -fsSL "$BASE_URL/scripts/send-email.py" -o "$SKILL_DIR/scripts/send-email.py"
curl -fsSL "$BASE_URL/scripts/check-email-config.sh" -o "$SKILL_DIR/scripts/check-email-config.sh"
curl -fsSL "$BASE_URL/scripts/auto-sync-trigger.sh" -o "$SKILL_DIR/scripts/auto-sync-trigger.sh"

# Download templates
curl -fsSL "$BASE_URL/templates/email-setup-help.txt" -o "$SKILL_DIR/templates/email-setup-help.txt"
curl -fsSL "$BASE_URL/templates/sync-template.md" -o "$SKILL_DIR/templates/sync-template.md"

# Download config template
curl -fsSL "$BASE_URL/config.json.template" -o "$SKILL_DIR/config.json.template"

echo "🔐 Setting permissions..."
# Make scripts executable
chmod +x "$SKILL_DIR"/scripts/*.sh "$SKILL_DIR"/scripts/*.py

# Create config from template if it doesn't exist
if [ ! -f "$SKILL_DIR/config.json" ]; then
    cp "$SKILL_DIR/config.json.template" "$SKILL_DIR/config.json"
    chmod 600 "$SKILL_DIR/config.json"
    echo "📝 Created config.json from template"
else
    echo "⚠️  config.json already exists, skipping"
fi

echo ""
echo "✅ session-sync skill installed successfully!"
echo ""
echo "📖 Next steps:"
echo "   1. Run: /session-sync --setup"
echo "      (This will guide you through Gmail configuration)"
echo ""
echo "   2. Or run: /session-sync"
echo "      (Will prompt for setup if not configured)"
echo ""
echo "⚠️  Note: This skill requires 'jq' for JSON parsing"
echo "   Install with: sudo apt-get install jq  (Linux/WSL)"
echo "              or: brew install jq           (macOS)"
echo ""
echo "📚 Documentation: https://github.com/sebpark/session-sync-skill"
echo ""
