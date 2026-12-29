#!/usr/bin/env bash
# Import commands from your local shell history into this VM's terminal history,
# so ble.sh can auto-suggest them (e.g. type `git cl` -> last `git clone ...`).
#
# Usage:
#   bash /content/import-history.sh /path/to/history-file
#   cat history-file | bash /content/import-history.sh
#
# Works with bash (~/.bash_history), zsh (~/.zsh_history / plain `history` output),
# and fish (~/.local/share/fish/fish_history).
set -euo pipefail

BASHRC="${HOME}/.bashrc"
HIST_TARGET="$(grep -m1 '^HISTFILE=' "${BASHRC}" 2>/dev/null | cut -d= -f2- | tr -d '"' || true)"
HIST_TARGET="${HIST_TARGET:-/content/my-commands.txt}"

INPUT="${1:-}"
if [[ -n "${INPUT}" && ! -r "${INPUT}" ]]; then
  echo "Cannot read file: ${INPUT}" >&2
  exit 1
fi

mkdir -p "$(dirname "${HIST_TARGET}")"
touch "${HIST_TARGET}"

INPUT="${INPUT}" HIST_TARGET="${HIST_TARGET}" python3 - <<'PY'
import os, re, sys

src = os.environ.get("INPUT") or None
hist_target = os.environ["HIST_TARGET"]

if src:
    with open(src, "r", encoding="utf-8", errors="replace") as f:
        raw = f.read().splitlines()
else:
    raw = sys.stdin.read().splitlines()

cmds = []
is_fish = any(line.lstrip().startswith("- cmd:") for line in raw)
if is_fish:
    for line in raw:
        m = re.match(r"\s*-\s*cmd:\s?(.*)$", line)
        if m:
            c = m.group(1).strip()
            # fish escapes newlines as \n
            c = c.replace("\\n", "\n")
            cmds.append(c)
else:
    pending = ""
    for line in raw:
        if pending:
            # zsh/bash multi-line continuation
            if line.endswith("\\"):
                pending += line[:-1] + "\n"
                continue
            else:
                line = pending + line
                pending = ""
        # ignore bash timestamp lines like #1699999999
        if re.fullmatch(r"#\d{9,}", line.strip()):
            continue
        # zsh extended history: ": 1699999999:0;command"
        m = re.match(r"^:\s*\d+:\d+;(.*)$", line)
        if m:
            line = m.group(1)
        # plain `history` output: "  123  command"
        m = re.match(r"^\s*\d+\s{1,2}(.*)$", line)
        if m:
            line = m.group(1)
        if line.endswith("\\"):
            pending = line[:-1] + "\n"
            continue
        if line.strip():
            cmds.append(line)

with open(hist_target, "r", encoding="utf-8", errors="replace") as f:
    existing = set(f.read().splitlines())

added = 0
with open(hist_target, "a", encoding="utf-8") as f:
    for c in cmds:
        c = c.rstrip("\n")
        if not c.strip() or c in existing:
            continue
        f.write(c + "\n")
        existing.add(c)
        added += 1

print(f"Imported {added} new command(s) into {hist_target}.")
PY

echo "Open a new terminal in VS Code (or run: history -r)."
echo "Then type 'git cl' (without Enter): the rest appears dimmed; Right Arrow accepts it."
