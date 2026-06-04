---
name: recover-ssh-agent
description: "Find and reuse a working forwarded SSH agent for GitHub operations after VS Code Remote SSH, ssh -A, Codex resume, or terminal/session restart loses SSH_AUTH_SOCK. Use when git push/fetch/pull or ssh -T git@github.com fails with publickey errors even though the user has SSH keys on their local machine, or when Codex needs to recover a valid ssh-agent socket on a remote host."
---

# Recover SSH Agent

## Workflow

The common failure is a stale `SSH_AUTH_SOCK`: VS Code Remote SSH forwards the user's local agent into a remote per-session socket, but that socket path changes after reconnects, restarts, or `codex resume`. Existing shells and Codex processes may keep the old path, so GitHub SSH fails with `Permission denied (publickey)`.

Use `scripts/find_ssh_agent.sh` before asking the user to reconfigure keys. It scans likely sockets, verifies agent access with `ssh-add -l`, and tests GitHub with `ssh -o BatchMode=yes -T git@github.com`.

## Commands

Find a working agent and print an export command:

```bash
/path/to/recover-ssh-agent/scripts/find_ssh_agent.sh
```

Use the found agent for one command:

```bash
/path/to/recover-ssh-agent/scripts/find_ssh_agent.sh -- git push
```

Evaluate the printed export in the current shell when a persistent interactive fix is useful:

```bash
eval "$(/path/to/recover-ssh-agent/scripts/find_ssh_agent.sh --print-export)"
```

## Agent Behavior

- Search current `SSH_AUTH_SOCK`, `/tmp/ssh-*/agent.*`, `/run/user/$(id -u)/ssh-agent.socket`, `/run/user/$(id -u)/keyring/ssh`, and `/run/user/$(id -u)/gnupg/S.gpg-agent.ssh`.
- Treat GitHub's successful shell-denied message as success: `successfully authenticated, but GitHub does not provide shell access`.
- If sandboxed commands cannot access sockets or network, retry the same command with escalated permissions when the user has asked to push/fetch or otherwise complete the Git operation.
- Do not change git remotes or rewrite repository history as part of recovery.
- If no agent works, report the tested sockets and suggest re-opening VS Code Remote SSH with agent forwarding or loading a key into a new agent.
