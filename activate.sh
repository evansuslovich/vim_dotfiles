#!/bin/bash

set -euo pipefail

dotfiles_dir=$(cd "$(dirname "$0")"; pwd)

if ! vim --version | grep -q '2nd user vimrc file'; then
  for name in vim vimrc vimrc.bundles; do
    rm -rf "${HOME}/.${name}"
    ln -s "${dotfiles_dir}/${name}" "${HOME}/.${name}"
  done
fi

if command -v nvim >/dev/null 2>&1; then
  mkdir -p "${HOME}/.config"
  rm -rf "${HOME}/.config/nvim"
  ln -s "${dotfiles_dir}/config/nvim" "${HOME}/.config/nvim"
fi

# tmux: link the main config and personal overrides (theme), and install TPM.
# An existing regular file is moved to <name>.bak instead of being deleted.
link_tmux_file() {
  local src="$1" dest="$2"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    mv "$dest" "${dest}.bak"
    echo "Moved existing $dest to ${dest}.bak"
  fi
  ln -sfn "$src" "$dest"
}

link_tmux_file "${dotfiles_dir}/tmux_example.conf" "${HOME}/.tmux.conf"
link_tmux_file "${dotfiles_dir}/tmux_user.conf" "${HOME}/.tmux.conf.user"

if command -v tmux >/dev/null 2>&1; then
  if [ ! -d "${HOME}/.tmux/plugins/tpm" ]; then
    git clone https://github.com/tmux-plugins/tpm "${HOME}/.tmux/plugins/tpm"
  fi

  # TPM's installer needs a running tmux server that has loaded the config.
  # Reload a running server (applies the theme now), then install the plugins
  # from a short-lived background session.
  if tmux has-session 2>/dev/null; then
    tmux source-file "${HOME}/.tmux.conf" || true
  fi
  tmux new-session -d -s activate-tpm
  "${HOME}/.tmux/plugins/tpm/bin/install_plugins" || true
  tmux kill-session -t activate-tpm || true
fi

vim +PlugInstall +PlugClean! +qall

if command -v nvim >/dev/null 2>&1; then
  nvim +PlugInstall +PlugClean! +qall
fi
