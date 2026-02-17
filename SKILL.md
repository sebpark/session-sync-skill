---
name: session-sync
description: Sync your Claude Code session to another machine via email. Use when the user asks to "sync this session", "send sync email", "sync to my other computer", or "save session state". Captures git status, uncommitted changes, environment, and generates paste-able restore commands.
user_invocable: true
---

# session-sync

You are handling the session-sync skill. This skill captures complete session state and emails formatted restore commands to sync work across machines.

## Skill Directory Structure

The skill is located at: `~/.claude/skills/session-sync/`

**Files:**
- `config.json` - Configuration storage (mode, credentials, preferences)
- `scripts/capture-state.sh` - Captures session state
- `scripts/format-restore.py` - Generates restore commands
- `scripts/send-email.py` - Sends email via Gmail SMTP
- `scripts/check-email-config.sh` - Validates email configuration
- `scripts/auto-sync-trigger.sh` - Handles auto-sync on session end
- `templates/email-setup-help.txt` - Gmail setup instructions
- `templates/sync-template.md` - Base template for sync documents

## Command Line Arguments

Parse the arguments provided by the user:

- **No arguments** - Run main sync process
- `--toggle` - Toggle between manual and auto mode
- `--status` - Display current mode and last sync time
- `--set-email <email>` - Set default recipient email
- `--setup` - Interactive setup wizard

## Implementation Logic

### Handle --setup

If `--setup` argument is provided:

1. Display a welcome message explaining the setup process
2. Read `templates/email-setup-help.txt` and display it to the user
3. Use AskUserQuestion to collect:
   - Gmail address (sender)
   - Gmail app password (16 characters)
   - Default recipient email (optional)
4. Update `config.json` with the collected values using the Edit tool
5. Ensure file permissions: `chmod 600 config.json`
6. Display success message
7. Exit

### Handle --status

If `--status` argument is provided:

1. Read `config.json`
2. Display formatted status:
   ```
   Session-Sync Status
   -------------------
   Mode: [manual/auto]
   Last sync: [timestamp or "Never"]
   Default email: [email or "Not set"]
   Gmail configured: [Yes/No]
   ```
3. Exit

### Handle --set-email <email>

If `--set-email` argument is provided:

1. Extract the email address from arguments
2. Read `config.json`
3. Update `default_email` field using the Edit tool
4. Display: "Default recipient email set to: <email>"
5. Exit

### Handle --toggle

If `--toggle` argument is provided:

1. Read `config.json` to get current mode
2. If mode is "manual":
   - Update config.json mode to "auto"
   - Check if `~/.claude/settings.json` exists
   - If not, create it with basic structure
   - Add or update the Stop hook using the Edit tool:
     ```json
     {
       "hooks": {
         "Stop": [
           {
             "matcher": "",
             "hooks": [
               {
                 "type": "command",
                 "command": "bash ~/.claude/skills/session-sync/scripts/auto-sync-trigger.sh",
                 "timeout": 30
               }
             ]
           }
         ]
       }
     }
     ```
   - Display: "✅ Auto-sync enabled. Session state will be emailed automatically when Claude Code stops."
   - Display: "⚠️ Make sure to set a default email with: /session-sync --set-email <your@email.com>"
3. If mode is "auto":
   - Update config.json mode to "manual"
   - Remove the Stop hook from `~/.claude/settings.json` using the Edit tool
   - Display: "✅ Auto-sync disabled. Use /session-sync to manually sync sessions."
4. Exit

### Main Sync Process (No Arguments)

Follow these steps in order:

#### Step 1: Check Gmail Configuration

1. Run: `bash scripts/check-email-config.sh`
2. If it exits with non-zero code (credentials not configured):
   - Read and display `templates/email-setup-help.txt`
   - Use AskUserQuestion to collect:
     - Gmail address (sender)
     - Gmail app password (16 characters)
   - Update `config.json` with credentials using Edit tool
   - Run: `chmod 600 config.json`
   - Display: "✅ Gmail credentials saved securely"

#### Step 2: Determine Recipient Email

1. Read `default_email` from `config.json`
2. If `default_email` is set (not null):
   - Use it automatically
   - Display: "Sending to: <default_email>"
   - Display: "(Change with: /session-sync --set-email <email>)"
3. If `default_email` is NOT set:
   - Use AskUserQuestion to ask: "What email address should receive the sync document?"
   - Save the entered email as `default_email` in config.json using Edit tool
   - Display: "✅ Saved as default recipient"

#### Step 3: Ask About Uncommitted Changes

Use AskUserQuestion to ask:
- Question: "Include uncommitted file changes in the sync?"
- Options:
  - "Yes" - Include diffs and untracked files
  - "No" - Only include git status summary

Store the answer in a variable `include_changes` (true/false)

#### Step 4: Capture Session State

1. Get current working directory: `pwd`
2. Create temp file: `mktemp /tmp/session-sync-state-XXXXXX.md`
3. Run: `bash scripts/capture-state.sh <temp_file> <working_dir> <include_changes>`
4. Store the temp file path

#### Step 5: Format Restore Commands

1. Create restore file: `mktemp /tmp/session-sync-restore-XXXXXX.md`
2. Run: `python3 scripts/format-restore.py <state_file> > <restore_file>`
3. Store the restore file path

#### Step 6: Combine Into Final Document

1. Create final file: `mktemp /tmp/session-sync-final-XXXXXX.md`
2. Append restore commands: `cat <restore_file> >> <final_file>`
3. Append separator: `echo -e "\n---\n" >> <final_file>`
4. Append captured state: `cat <state_file> >> <final_file>`
5. Also copy to stable location: `cp <final_file> /tmp/session-sync-latest.md`

#### Step 7: Send Email

1. Read Gmail credentials from `config.json`:
   - `gmail_address`
   - `gmail_app_password`
2. Get recipient email (from step 2)
3. Create subject: `"Claude Code Session Sync - $(date +%Y-%m-%d)"`
4. Run: `python3 scripts/send-email.py <gmail_address> <gmail_password> <recipient_email> <subject> <final_file>`
5. If successful:
   - Display: "✅ Session sync sent to <recipient_email>"
   - Display: "Check your email for paste-able restore commands"
6. If failed:
   - Display: "❌ Failed to send email"
   - Display: "Sync document saved at: /tmp/session-sync-latest.md"
   - Display: "You can manually email this file or fix your configuration"

#### Step 8: Update Configuration

1. Get current timestamp: `date '+%Y-%m-%d %H:%M:%S'`
2. Update `config.json` field `last_sync_time` to current timestamp using Edit tool

#### Step 9: Clean Up

1. Remove temporary files (but keep /tmp/session-sync-latest.md):
   - `rm -f <state_file> <restore_file> <final_file>`

## Error Handling

- **Not in git repository**: Continue with sync (still capture working directory and environment)
- **No working directory**: Use `$HOME` as fallback
- **Email send fails**: Keep final document in `/tmp/session-sync-latest.md` with clear error message
- **Missing dependencies (jq)**: Display error and suggest: `apt-get install jq` or `brew install jq`

## Important Notes

1. **Always use absolute paths** when referencing skill files (start with `~/.claude/skills/session-sync/`)
2. **Use Edit tool for config changes** - Never use sed or manual file manipulation
3. **Set permissions after credential updates**: Always run `chmod 600 config.json` after storing credentials
4. **Display clear feedback**: Show what's happening at each step
5. **Handle missing config gracefully**: Create default config if it doesn't exist
6. **Temp file cleanup**: Always clean up temp files except `/tmp/session-sync-latest.md`

## Security

- Gmail app password is stored in `config.json` with chmod 600
- Never display credentials in output
- Never commit config.json to version control
- App passwords can be revoked at any time from Google Account settings

## Usage Examples

**First time setup:**
```
User: /session-sync --setup
You: [Guide through Gmail setup and configuration]
```

**Manual sync:**
```
User: /session-sync
You: [Check config → Ask for email → Ask about changes → Send sync]
```

**Toggle auto-sync:**
```
User: /session-sync --toggle
You: [Toggle mode and update hooks]
```

**Check status:**
```
User: /session-sync --status
You: [Display current configuration]
```

**Set default email:**
```
User: /session-sync --set-email me@example.com
You: [Update config.json with default email]
```
