# terminal-autosuggest

Turn any Bash terminal (e.g. the vscode.dev / Colab VM terminal) into a fish/zsh-style auto-suggesting terminal, using a simple editable command file. Works offline once cloned because `ble.sh` is bundled in the repository.

## Install on a fresh VM

```bash
git clone https://github.com/akbargherbal/terminal-autosuggest.git
cd terminal-autosuggest
bash install.sh
```

Then open a **new** terminal in VS Code (or run `source ~/.bashrc`).

The installer is idempotent: running it again will not duplicate settings and will not overwrite your existing commands file.

## Add / edit commands

The commands file is:

```bash
/content/my-commands.txt
```

Edit it from vscode.dev and add one command per line, for example:

```bash
git clone https://github.com/user/repo.git
```

After saving, do one of:
- Open a new terminal, or
- Run `history -r` in the current terminal.

Then type the beginning of a command (e.g. `git cl`):
- The rest appears dimmed as a suggestion.
- `Right Arrow` accepts the suggestion **without executing** it.
- `Enter` executes it.
- `Up Arrow` cycles through earlier matching commands.

Notes:
- The last matching line in the file is suggested first.
- Every command you execute in that terminal is appended automatically to `/content/my-commands.txt`.
- To use a different path for the commands file:
  ```bash
  HISTFILE_PATH="$HOME/my-commands.txt" bash install.sh
  ```

## What `install.sh` does

1. Installs the bundled `ble.sh` to `~/.local/share/blesh/`.
2. Adds the ble.sh initialization lines to `~/.bashrc` (once).
3. Sets `HISTFILE=/content/my-commands.txt` (or `HISTFILE_PATH`) in `~/.bashrc`.
4. Copies `my-commands.txt` into place only if it does not already exist.

## Repository contents

- `install.sh`: installation script.
- `my-commands.txt`: starter commands file.
- `ble-nightly.tar.xz`: bundled ble.sh release (no internet needed during install).
- `extras/import-history.sh`: optional helper to import selected commands from bash/zsh/fish/PowerShell history.
- `extras/vscode-keybindings.json`: optional VS Code terminal keybindings to insert commands.
