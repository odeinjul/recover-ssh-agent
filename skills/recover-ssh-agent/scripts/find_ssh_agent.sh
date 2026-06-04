#!/usr/bin/env bash
set -euo pipefail

host="${RECOVER_SSH_AGENT_HOST:-git@github.com}"
print_export=0
verbose=0
declare -a command=()

usage() {
  cat <<'USAGE'
Usage:
  find_ssh_agent.sh [--print-export] [--verbose]
  find_ssh_agent.sh [--verbose] -- <command> [args...]

Find an SSH_AUTH_SOCK that can authenticate to GitHub. With -- <command>,
execute the command with the discovered SSH_AUTH_SOCK.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --print-export)
      print_export=1
      shift
      ;;
    --verbose)
      verbose=1
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    --)
      shift
      command=("$@")
      break
      ;;
    *)
      echo "unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

declare -a candidates=()
add_candidate() {
  local sock="$1"
  [[ -n "$sock" ]] || return 0
  [[ -S "$sock" ]] || return 0
  local existing
  for existing in "${candidates[@]:-}"; do
    [[ "$existing" == "$sock" ]] && return 0
  done
  candidates+=("$sock")
}

add_candidate "${SSH_AUTH_SOCK:-}"

shopt -s nullglob
for sock in \
  /tmp/ssh-*/agent.* \
  "/run/user/$(id -u)/ssh-agent.socket" \
  "/run/user/$(id -u)/keyring/ssh" \
  "/run/user/$(id -u)/gnupg/S.gpg-agent.ssh"; do
  add_candidate "$sock"
done
shopt -u nullglob

if [[ "${#candidates[@]}" -eq 0 ]]; then
  echo "no ssh-agent sockets found" >&2
  exit 1
fi

declare -a tested=()
for sock in "${candidates[@]}"; do
  tested+=("$sock")
  [[ "$verbose" -eq 1 ]] && echo "testing $sock" >&2

  if ! identities="$(SSH_AUTH_SOCK="$sock" ssh-add -l 2>&1)"; then
    [[ "$verbose" -eq 1 ]] && printf '%s\n' "$identities" >&2
    continue
  fi
  if grep -qi "no identities" <<<"$identities"; then
    [[ "$verbose" -eq 1 ]] && printf '%s\n' "$identities" >&2
    continue
  fi

  set +e
  ssh_output="$(
    SSH_AUTH_SOCK="$sock" ssh \
      -o BatchMode=yes \
      -o StrictHostKeyChecking=accept-new \
      -T "$host" 2>&1
  )"
  ssh_status=$?
  set -e

  if grep -q "successfully authenticated" <<<"$ssh_output"; then
    if [[ "${#command[@]}" -gt 0 ]]; then
      exec env SSH_AUTH_SOCK="$sock" "${command[@]}"
    fi
    if [[ "$print_export" -eq 1 ]]; then
      printf 'export SSH_AUTH_SOCK=%q\n' "$sock"
    else
      printf '%s\n' "$sock"
    fi
    exit 0
  fi

  [[ "$verbose" -eq 1 ]] && {
    printf '%s\n' "$ssh_output" >&2
    echo "ssh status=$ssh_status" >&2
  }
done

echo "no usable ssh-agent found for $host" >&2
echo "tested sockets:" >&2
printf '  %s\n' "${tested[@]}" >&2
exit 1
