#!/bin/bash

printf '\n============================================================\n'
printf "                     Setting up opencode"
printf '\n============================================================\n'

DEST="${HOME}/.config/opencode"
mkdir -p "$DEST"

# install
if $INSTALL; then
  printf "\t Installing opencode...\n"

  # the installer adds ~/.opencode/bin to PATH itself; the zshrc dotfile
  # already exports it, so skip the installer's shell config edits
  curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path
fi

cd "${DOTFILES_HOME}/dotfiles/opencode"
stow --target="$DEST" .

printf "==================== opencode setup complete ====================\n\n"

cd "$DOTFILES_SETUP"
