# Recover SSH Agent

Recover SSH Agent is a Codex skill for finding a working forwarded SSH agent on a remote Linux host after a VS Code Remote SSH reconnect, `ssh -A` session change, or `codex resume` leaves `SSH_AUTH_SOCK` pointing at a stale socket.

It is useful when GitHub SSH operations fail like this even though your local machine still has the right key:

```text
git@github.com: Permission denied (publickey).
fatal: Could not read from remote repository.
```

## Problem

VS Code Remote SSH and `ssh -A` forward your local SSH agent into the remote host through a temporary Unix socket such as:

```text
/tmp/ssh-XXXXYrGTio/agent.1456730
```

When the remote connection restarts, a new socket may be created. Long-lived shells, resumed Codex processes, and existing terminal sessions can keep the old `SSH_AUTH_SOCK`, so `git push`, `git fetch`, or `ssh -T git@github.com` fails even though the key still exists locally.

## What This Provides

- A Codex skill at `skills/recover-ssh-agent/`.
- A deterministic helper script that scans likely agent sockets.
- GitHub SSH authentication checks using `ssh -o BatchMode=yes -T git@github.com`.
- A command wrapper mode for running `git push` or other SSH-backed commands with the recovered socket.

## Install

Copy the skill into your Codex skills directory:

```bash
mkdir -p "${CODEX_HOME:-$HOME/.codex}/skills"
cp -a skills/recover-ssh-agent "${CODEX_HOME:-$HOME/.codex}/skills/"
```

Restart or resume Codex so the skill metadata is discovered.

## Use

Find a usable forwarded SSH agent:

```bash
skills/recover-ssh-agent/scripts/find_ssh_agent.sh --print-export
```

Apply it in the current shell:

```bash
eval "$(skills/recover-ssh-agent/scripts/find_ssh_agent.sh --print-export)"
```

Run one command with the recovered socket:

```bash
skills/recover-ssh-agent/scripts/find_ssh_agent.sh -- git push
```

Ask Codex explicitly:

```text
Use $recover-ssh-agent to fix GitHub SSH auth and retry git push.
```

## Search Strategy

The helper checks:

- the current `SSH_AUTH_SOCK`;
- `/tmp/ssh-*/agent.*`;
- `/run/user/$(id -u)/ssh-agent.socket`;
- `/run/user/$(id -u)/keyring/ssh`;
- `/run/user/$(id -u)/gnupg/S.gpg-agent.ssh`.

Each candidate is tested with:

```bash
ssh-add -l
ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -T git@github.com
```

GitHub's expected success response is:

```text
Hi USERNAME! You've successfully authenticated, but GitHub does not provide shell access.
```

## Repository Layout

```text
.
├── README.md
├── LICENSE
├── CONTRIBUTING.md
└── skills/
    └── recover-ssh-agent/
        ├── SKILL.md
        ├── agents/
        │   └── openai.yaml
        └── scripts/
            └── find_ssh_agent.sh
```

## Security Notes

This project does not store private keys, read private key files, or modify SSH configuration. It only discovers existing agent sockets and asks the agent whether it has identities that can authenticate to GitHub.

Review any discovered socket path before exporting it in a shared machine environment.

## License

MIT.
