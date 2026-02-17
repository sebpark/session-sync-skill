#!/usr/bin/env bash
# Captures complete session state for syncing across machines

set -euo pipefail

# Arguments
OUTPUT_FILE="${1:-}"
WORKING_DIR="${2:-$(pwd)}"
INCLUDE_CHANGES="${3:-false}"

if [ -z "$OUTPUT_FILE" ]; then
    echo "Usage: $0 <output_file> [working_dir] [include_changes]" >&2
    exit 1
fi

# Start markdown document
cat > "$OUTPUT_FILE" << 'EOF'
# Session State Capture

EOF

# Timestamp
echo "**Captured:** $(date '+%Y-%m-%d %H:%M:%S')" >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"

# Working Directory
echo "## Working Directory" >> "$OUTPUT_FILE"
echo '```' >> "$OUTPUT_FILE"
echo "$WORKING_DIR" >> "$OUTPUT_FILE"
echo '```' >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"

# Change to working directory
cd "$WORKING_DIR" 2>/dev/null || {
    echo "⚠️ Could not access working directory: $WORKING_DIR" >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"
    exit 0
}

# Git Repository Information
if git rev-parse --git-dir > /dev/null 2>&1; then
    echo "## Git Repository" >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"

    # Remote URL
    echo "**Remote URL:**" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
    git remote -v 2>/dev/null || echo "No remotes configured" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"

    # Current Branch
    CURRENT_BRANCH=$(git branch --show-current 2>/dev/null || echo "detached HEAD")
    echo "**Current Branch:** \`$CURRENT_BRANCH\`" >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"

    # Recent Commits
    echo "**Recent Commits:**" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
    git log --oneline -5 2>/dev/null || echo "No commits yet" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"

    # Git Status
    echo "**Status:**" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
    git status --short 2>/dev/null || echo "Clean working tree" >> "$OUTPUT_FILE"
    echo '```' >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"

    # Uncommitted Changes (if requested)
    if [ "$INCLUDE_CHANGES" = "true" ]; then
        echo "## Uncommitted Changes" >> "$OUTPUT_FILE"
        echo "" >> "$OUTPUT_FILE"

        # Staged changes
        if git diff --cached --quiet 2>/dev/null; then
            echo "**Staged Changes:** None" >> "$OUTPUT_FILE"
        else
            echo "**Staged Changes:**" >> "$OUTPUT_FILE"
            echo '```diff' >> "$OUTPUT_FILE"
            git diff --cached 2>/dev/null >> "$OUTPUT_FILE"
            echo '```' >> "$OUTPUT_FILE"
        fi
        echo "" >> "$OUTPUT_FILE"

        # Unstaged changes
        if git diff --quiet 2>/dev/null; then
            echo "**Unstaged Changes:** None" >> "$OUTPUT_FILE"
        else
            echo "**Unstaged Changes:**" >> "$OUTPUT_FILE"
            echo '```diff' >> "$OUTPUT_FILE"
            git diff 2>/dev/null >> "$OUTPUT_FILE"
            echo '```' >> "$OUTPUT_FILE"
        fi
        echo "" >> "$OUTPUT_FILE"

        # Untracked files
        UNTRACKED=$(git ls-files --others --exclude-standard 2>/dev/null)
        if [ -z "$UNTRACKED" ]; then
            echo "**Untracked Files:** None" >> "$OUTPUT_FILE"
        else
            echo "**Untracked Files:**" >> "$OUTPUT_FILE"
            echo '```' >> "$OUTPUT_FILE"
            echo "$UNTRACKED" >> "$OUTPUT_FILE"
            echo '```' >> "$OUTPUT_FILE"
        fi
        echo "" >> "$OUTPUT_FILE"
    fi
else
    echo "## Git Repository" >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"
    echo "⚠️ Not a git repository" >> "$OUTPUT_FILE"
    echo "" >> "$OUTPUT_FILE"
fi

# Environment Detection
echo "## Environment Detection" >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"

DETECTED=false

# Node.js
if [ -f "package.json" ]; then
    echo "- **Node.js** project detected (package.json found)" >> "$OUTPUT_FILE"
    DETECTED=true
    if [ -f "package-lock.json" ]; then
        echo "  - Package manager: npm" >> "$OUTPUT_FILE"
    elif [ -f "yarn.lock" ]; then
        echo "  - Package manager: yarn" >> "$OUTPUT_FILE"
    elif [ -f "pnpm-lock.yaml" ]; then
        echo "  - Package manager: pnpm" >> "$OUTPUT_FILE"
    elif [ -f "bun.lockb" ]; then
        echo "  - Package manager: bun" >> "$OUTPUT_FILE"
    fi
fi

# Python
if [ -f "requirements.txt" ] || [ -f "pyproject.toml" ] || [ -f "setup.py" ]; then
    echo "- **Python** project detected" >> "$OUTPUT_FILE"
    DETECTED=true
    if [ -d "venv" ] || [ -d ".venv" ]; then
        echo "  - Virtual environment detected" >> "$OUTPUT_FILE"
    fi
    if [ -f "pyproject.toml" ]; then
        echo "  - Poetry/modern Python project (pyproject.toml)" >> "$OUTPUT_FILE"
    fi
fi

# Rust
if [ -f "Cargo.toml" ]; then
    echo "- **Rust** project detected (Cargo.toml found)" >> "$OUTPUT_FILE"
    DETECTED=true
fi

# Go
if [ -f "go.mod" ]; then
    echo "- **Go** project detected (go.mod found)" >> "$OUTPUT_FILE"
    DETECTED=true
fi

# PHP
if [ -f "composer.json" ]; then
    echo "- **PHP** project detected (composer.json found)" >> "$OUTPUT_FILE"
    DETECTED=true
fi

# Ruby
if [ -f "Gemfile" ]; then
    echo "- **Ruby** project detected (Gemfile found)" >> "$OUTPUT_FILE"
    DETECTED=true
fi

# Java/Maven
if [ -f "pom.xml" ]; then
    echo "- **Java/Maven** project detected (pom.xml found)" >> "$OUTPUT_FILE"
    DETECTED=true
fi

# Java/Gradle
if [ -f "build.gradle" ] || [ -f "build.gradle.kts" ]; then
    echo "- **Java/Gradle** project detected (build.gradle found)" >> "$OUTPUT_FILE"
    DETECTED=true
fi

if [ "$DETECTED" = "false" ]; then
    echo "⚠️ No recognized project type detected" >> "$OUTPUT_FILE"
fi

echo "" >> "$OUTPUT_FILE"

# Claude Code Context
echo "## Claude Code Context" >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"
echo "**Session ID:** ${CLAUDE_SESSION_ID:-N/A}" >> "$OUTPUT_FILE"
echo "**Timestamp:** $(date '+%Y-%m-%d %H:%M:%S %Z')" >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"

echo "✅ State capture complete: $OUTPUT_FILE" >&2
