# Session-Sync Skill for Claude Code

> Sync your Claude Code session across machines via email. Capture git status, uncommitted changes, environment setup, and get paste-able restore commands.

## Features

- 📧 **Email-based sync** - Uses Gmail SMTP to send session state
- 🔄 **Complete state capture** - Working directory, git status, uncommitted changes, environment
- 📋 **Paste-able restore commands** - Numbered steps to restore your session on another machine
- 🔐 **Secure credentials** - Gmail App Password stored with chmod 600
- ⚙️ **Auto-sync mode** - Optional automatic syncing when Claude Code stops
- 🌍 **Multi-language support** - Detects Node.js, Python, Rust, Go, PHP, Ruby, Java projects
- 🎯 **Default recipient** - Set once, use many times

## Installation

### One-Line Install

```bash
curl -fsSL https://raw.githubusercontent.com/sebpark/session-sync-skill/main/install.sh | bash
```

### Manual Install

```bash
git clone https://github.com/sebpark/session-sync-skill.git
cd session-sync-skill
./install.sh
```

## Quick Start

### 1. Setup Gmail Credentials

Run the interactive setup wizard:

```bash
/session-sync --setup
```

This will guide you through:
- Creating a Gmail App Password
- Configuring your sender email
- Setting a default recipient (optional)

### 2. Sync Your Session

```bash
/session-sync
```

You'll be asked:
- Whether to include uncommitted file changes
- Then an email will be sent with your complete session state

### 3. Restore on Another Machine

Check your email for the session sync document. It contains numbered steps like:

```bash
1. Navigate to working directory:
   cd /path/to/project

2. Clone repository (if not already present):
   git clone git@github.com:user/repo.git
   cd repo

3. Checkout correct branch:
   git fetch
   git checkout feature-branch
   git pull

4. Install dependencies:
   npm install

5. Resume work in Claude Code
```

## Requirements

- **Claude Code** - This is a Claude Code skill
- **jq** - JSON parsing utility
  - Linux/WSL: `sudo apt-get install jq`
  - macOS: `brew install jq`
- **Gmail account** with 2-Step Verification enabled
- **Gmail App Password** (not your regular password)

## Gmail App Password Setup

The skill uses Gmail SMTP to send emails. You need an App Password:

1. **Enable 2-Step Verification**
   - Go to: https://myaccount.google.com/security
   - Enable "2-Step Verification"

2. **Create App Password**
   - Visit: https://myaccount.google.com/apppasswords
   - App name: "Claude Code Session Sync"
   - Click "Create"
   - Copy the 16-character password

3. **Configure session-sync**
   - Run: `/session-sync --setup`
   - Enter your Gmail address and App Password

## Usage

### Commands

```bash
# Interactive setup wizard
/session-sync --setup

# Sync current session
/session-sync

# Check status
/session-sync --status

# Toggle auto-sync mode
/session-sync --toggle

# Set default recipient email
/session-sync --set-email me@example.com
```

### Manual Mode (Default)

Run `/session-sync` whenever you want to sync:

- Prompts for whether to include uncommitted changes
- Sends email to your default recipient
- Returns immediately

### Auto-Sync Mode

Enable with `/session-sync --toggle`:

- Automatically syncs when Claude Code stops
- Uses your default recipient (must be set)
- No prompts (runs silently in background)

## What Gets Synced?

### Always Included

- **Working directory** - Full path to your project
- **Git repository info** - Remote URL, current branch, recent commits
- **Git status** - Summary of staged/unstaged/untracked files
- **Environment detection** - Project type (Node, Python, Rust, etc.)
- **Restore commands** - Paste-able steps to recreate the session

### Optional (You Choose)

- **Uncommitted changes** - Full diffs of staged and unstaged changes
- **Untracked files** - List of files not in version control

## Configuration

Configuration is stored in: `~/.claude/skills/session-sync/config.json`

```json
{
  "mode": "manual",
  "last_sync_time": "2026-02-16 21:04:09",
  "default_email": "me@example.com",
  "include_changes_default": false,
  "gmail_address": "sender@gmail.com",
  "gmail_app_password": "your-app-password"
}
```

**Security:** File permissions are set to `600` (only you can read it).

## Example Email Output

**Subject:** `Claude Code Session Sync - 2026-02-16`

**Body:**

```markdown
# Session Restore Commands
# Paste these into Claude Code on your target machine

1. Navigate to working directory:
   cd /home/user/Projects/my-project

2. Clone repository (if not already present):
   git clone git@github.com:user/my-project.git
   cd my-project

3. Checkout correct branch:
   git fetch
   git checkout feature-branch
   git pull

4. Install dependencies:
   npm install

5. Resume work in Claude Code

---

# Captured State Details

## Working Directory
/home/user/Projects/my-project

## Git Repository
Remote URL: git@github.com:user/my-project.git
Current Branch: feature-branch
Status: Modified files, untracked files

## Environment Detection
- Node.js project detected (package.json found)
- Package manager: npm

...
```

## Troubleshooting

### "jq is required but not installed"

Install jq:
```bash
# Linux/WSL
sudo apt-get install jq

# macOS
brew install jq
```

### "Gmail authentication failed"

- Verify 2-Step Verification is enabled
- Generate a new App Password
- Make sure you're using the App Password (not your regular Gmail password)

### "Email send fails"

- Check your internet connection
- Verify Gmail credentials in `~/.claude/skills/session-sync/config.json`
- The sync document is saved at `/tmp/session-sync-latest.md` as a backup

### Auto-sync not working

- Make sure you've set a default recipient: `/session-sync --set-email <email>`
- Check that mode is "auto": `/session-sync --status`
- Verify Gmail credentials are configured

## How It Works

1. **State Capture** - `capture-state.sh` captures your session:
   - Working directory, git status, environment
   - Optional: uncommitted changes (diffs, untracked files)

2. **Restore Formatting** - `format-restore.py` generates:
   - Numbered restoration steps
   - Project-specific dependency installation commands

3. **Email Sending** - `send-email.py` uses Gmail SMTP:
   - Combines restore commands + captured state
   - Sends to your configured recipient
   - Saves backup to `/tmp/session-sync-latest.md`

4. **Configuration** - `config.json` stores:
   - Gmail credentials (chmod 600)
   - Default recipient email
   - Last sync timestamp
   - Mode (manual/auto)

## Use Cases

### Multi-Machine Development

Working on desktop and laptop? Sync your exact session state:
- Desktop: Make changes, `/session-sync`
- Laptop: Check email, paste restore commands, continue coding

### Project Handoffs

Share exact project setup with teammates:
- Capture git state, dependencies, environment
- Email contains everything needed to get started

### Session Backups

Create snapshots of your work:
- Uncommitted changes backed up via email
- Restore commands if you need to recreate the environment

### Remote Collaboration

Syncing session state to remote machines:
- Paste restore commands in SSH session
- Exact replication of local environment

## Security

- **App Passwords** are safer than your Gmail password
- Can be revoked anytime at https://myaccount.google.com/apppasswords
- `config.json` has chmod 600 (only you can read it)
- Never commit `config.json` to version control
- Credentials never displayed in command output

## Contributing

Contributions welcome! Feel free to:
- Report bugs
- Suggest features
- Submit pull requests

## License

MIT License - See LICENSE file for details

## Author

Created by [@sebpark](https://github.com/sebpark)

## Support

- GitHub Issues: https://github.com/sebpark/session-sync-skill/issues
- Documentation: This README
- Claude Code Help: `/help`

---

**Made for [Claude Code](https://claude.com/claude-code)**
