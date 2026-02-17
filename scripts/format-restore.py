#!/usr/bin/env python3
"""
Formats captured session state into paste-able restore commands.
Parses markdown state file and generates numbered restoration steps.
"""

import sys
import re
from pathlib import Path


def parse_state_file(state_file):
    """Parse captured state file and extract key information."""
    with open(state_file, 'r') as f:
        content = f.read()

    state = {
        'working_dir': None,
        'git_remote': None,
        'git_branch': None,
        'git_status': None,
        'has_uncommitted': False,
        'environment': []
    }

    # Extract working directory
    wd_match = re.search(r'## Working Directory\s*```\s*(.+?)\s*```', content, re.DOTALL)
    if wd_match:
        state['working_dir'] = wd_match.group(1).strip()

    # Extract git remote (first origin URL)
    remote_match = re.search(r'## Git Repository.*?\*\*Remote URL:\*\*\s*```\s*origin\s+(.+?)\s+\(fetch\)', content, re.DOTALL)
    if remote_match:
        state['git_remote'] = remote_match.group(1).strip()

    # Extract current branch
    branch_match = re.search(r'\*\*Current Branch:\*\*\s*`(.+?)`', content)
    if branch_match:
        state['git_branch'] = branch_match.group(1).strip()

    # Check for uncommitted changes
    if '## Uncommitted Changes' in content:
        state['has_uncommitted'] = True

    # Extract environment type
    if 'Node.js** project' in content:
        # Detect package manager
        if 'npm' in content:
            state['environment'].append('npm install')
        elif 'yarn' in content:
            state['environment'].append('yarn install')
        elif 'pnpm' in content:
            state['environment'].append('pnpm install')
        elif 'bun' in content:
            state['environment'].append('bun install')
        else:
            state['environment'].append('npm install')

    if 'Python** project' in content:
        if 'pyproject.toml' in content:
            state['environment'].append('pip install -e .')
        else:
            state['environment'].append('pip install -r requirements.txt')

        if 'Virtual environment' in content:
            state['environment'].insert(0, 'python3 -m venv venv && source venv/bin/activate')

    if 'Rust** project' in content:
        state['environment'].append('cargo build')

    if 'Go** project' in content:
        state['environment'].append('go mod download')

    if 'PHP** project' in content:
        state['environment'].append('composer install')

    if 'Ruby** project' in content:
        state['environment'].append('bundle install')

    if 'Java/Maven** project' in content:
        state['environment'].append('mvn install')

    if 'Java/Gradle** project' in content:
        state['environment'].append('./gradlew build')

    return state


def generate_restore_commands(state):
    """Generate numbered restoration steps."""
    output = []

    output.append("# Session Restore Commands")
    output.append("# Paste these into Claude Code on your target machine")
    output.append("")

    step = 1

    # Step: Navigate to working directory
    if state['working_dir']:
        output.append(f"{step}. Navigate to working directory:")
        output.append("   ```bash")
        output.append(f"   cd {state['working_dir']}")
        output.append("   ```")
        output.append("")
        step += 1

    # Step: Clone repository (if git remote exists)
    if state['git_remote']:
        repo_name = Path(state['working_dir']).name if state['working_dir'] else 'repo'
        output.append(f"{step}. Clone repository (if not already present):")
        output.append("   ```bash")
        output.append(f"   git clone {state['git_remote']}")
        output.append(f"   cd {repo_name}")
        output.append("   ```")
        output.append("")
        step += 1

        # Step: Checkout branch
        if state['git_branch'] and state['git_branch'] != 'detached HEAD':
            output.append(f"{step}. Checkout correct branch:")
            output.append("   ```bash")
            output.append("   git fetch")
            output.append(f"   git checkout {state['git_branch']}")
            output.append("   git pull")
            output.append("   ```")
            output.append("")
            step += 1

    # Step: Install dependencies
    if state['environment']:
        output.append(f"{step}. Install dependencies:")
        output.append("   ```bash")
        for cmd in state['environment']:
            output.append(f"   {cmd}")
        output.append("   ```")
        output.append("")
        step += 1

    # Note about uncommitted changes
    if state['has_uncommitted']:
        output.append(f"{step}. Apply uncommitted changes:")
        output.append("   ⚠️ Uncommitted changes were captured in the state details below.")
        output.append("   Review and manually apply as needed.")
        output.append("")
        step += 1

    # Final step
    output.append(f"{step}. Resume work in Claude Code:")
    output.append("   You should now be in the same state as the synced session.")
    output.append("")

    return '\n'.join(output)


def main():
    if len(sys.argv) != 2:
        print("Usage: format-restore.py <state_file>", file=sys.stderr)
        sys.exit(1)

    state_file = sys.argv[1]

    if not Path(state_file).exists():
        print(f"Error: State file not found: {state_file}", file=sys.stderr)
        sys.exit(1)

    state = parse_state_file(state_file)
    restore_commands = generate_restore_commands(state)

    print(restore_commands)


if __name__ == '__main__':
    main()
