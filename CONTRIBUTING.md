# Contributing

Keep changes small and focused. This repository is intentionally simple: one Codex skill and one shell helper.

Before submitting changes:

```bash
bash -n skills/recover-ssh-agent/scripts/find_ssh_agent.sh
python3 /users/shurangw/.codex/skills/.system/skill-creator/scripts/quick_validate.py skills/recover-ssh-agent
```

When changing socket discovery behavior, include the exact environment or failure mode that motivated the change, such as VS Code Remote SSH, `ssh -A`, gpg-agent, or Codex resume.
