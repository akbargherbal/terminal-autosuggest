#!/usr/bin/env bash
# Install terminal auto-suggestions (ble.sh) + editable command list on this VM.
# Idempotent: safe to run again; your /content/my-commands.txt is never overwritten.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BLE_TAR="${SCRIPT_DIR}/ble-nightly.tar.xz"
BASHRC="${HOME}/.bashrc"
HISTFILE_PATH="${HISTFILE_PATH:-/content/my-commands.txt}"

if [[ -z ${USER-} ]]; then
  USER="$(id -un)"
  export USER
fi

# 1) Install bundled ble.sh
if [[ ! -r "${BLE_TAR}" ]]; then
  echo "Missing bundled ble.sh archive: ${BLE_TAR}" >&2
  exit 1
fi
tmp_ble="$(mktemp -d /tmp/blesh-install.XXXXXX)"
trap 'rm -rf "${tmp_ble}"' EXIT
tar -xJf "${BLE_TAR}" -C "${tmp_ble}"
bash "${tmp_ble}/ble-nightly/ble.sh" --install "${HOME}/.local/share" >/dev/null
rm -rf "${tmp_ble}"
trap - EXIT

# 2) Make sure ~/.bashrc loads ble.sh (idempotent)
if ! grep -q 'ble.sh: fish/zsh-style auto-suggestions' "${BASHRC}" 2>/dev/null; then
  tmp_rc="$(mktemp /tmp/bashrc.XXXXXX)"
  if [[ -f "${BASHRC}" ]]; then
    awk '
      { print }
      /^\[ -z "\$PS1" \] && return$/ && !done {
        print ""
        print "# ble.sh: fish/zsh-style auto-suggestions from command history"
        print "if [[ -z ${USER-} ]]; then USER=$(id -un); export USER; fi"
        print "if [[ -r \"$HOME/.local/share/blesh/ble.sh\" ]]; then"
        print "    source -- \"$HOME/.local/share/blesh/ble.sh\" --attach=none"
        print "fi"
        done=1
      }
    ' "${BASHRC}" > "${tmp_rc}"
  else
    cat > "${tmp_rc}" <<'RC'
# ble.sh: fish/zsh-style auto-suggestions from command history
if [[ -z ${USER-} ]]; then USER=$(id -un); export USER; fi
if [[ -r "$HOME/.local/share/blesh/ble.sh" ]]; then
    source -- "$HOME/.local/share/blesh/ble.sh" --attach=none
fi
RC
  fi
  cat "${tmp_rc}" > "${BASHRC}"
  rm -f "${tmp_rc}"
fi

if ! grep -q 'ble.sh: attach after all bashrc settings are loaded' "${BASHRC}" 2>/dev/null; then
  printf '\n# ble.sh: attach after all bashrc settings are loaded\n[[ ! ${BLE_VERSION-} ]] || ble-attach\n' >> "${BASHRC}"
fi

# 3) Use the editable command file as bash history
if grep -q '^HISTFILE=' "${BASHRC}" 2>/dev/null; then
  sed -i "s|^HISTFILE=.*|HISTFILE=${HISTFILE_PATH}|" "${BASHRC}"
else
  printf '\nHISTFILE=%s\n' "${HISTFILE_PATH}" >> "${BASHRC}"
fi

mkdir -p "$(dirname "${HISTFILE_PATH}")"
if [[ ! -f "${HISTFILE_PATH}" ]]; then
  cp "${SCRIPT_DIR}/my-commands.txt" "${HISTFILE_PATH}"
fi
touch "${HISTFILE_PATH}"
chmod 600 "${HISTFILE_PATH}"

echo "Installed."
echo "Commands file: ${HISTFILE_PATH}"
echo "  - Edit it and add one command per line."
echo "  - Run 'history -r' in an open terminal, or just open a new terminal."
echo "  - Type the start of a command (e.g. 'git cl') and press Right Arrow to accept, Enter to run."
