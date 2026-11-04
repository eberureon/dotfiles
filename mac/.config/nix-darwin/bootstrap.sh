#!/usr/bin/env bash
# Set up a fresh Mac with this nix-darwin config.
#
# Usage: ./bootstrap.sh [host]
#   host  darwinConfiguration to activate. Defaults to the Mac's LocalHostName
#         if a config with that name exists, otherwise "default".
#
# Safe to run again: every step is skipped when it's already done.
set -euo pipefail

FLAKE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_LINK="$HOME/.config/nix-darwin"
NIX="nix --extra-experimental-features nix-command --extra-experimental-features flakes"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# 1. Xcode Command Line Tools (git, compilers)
if ! xcode-select -p >/dev/null 2>&1; then
  info "Installing Xcode Command Line Tools, rerun this script when the installer has finished"
  xcode-select --install
  exit 0
fi

# 2. Homebrew (nix-homebrew adopts it on the first switch)
if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ]; then
  info "Installing Homebrew"
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

# 3. Nix
if ! command -v nix >/dev/null 2>&1; then
  if [ ! -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
    info "Installing Nix"
    sh <(curl -L https://nixos.org/nix/install) --daemon --yes
  fi
  # shellcheck disable=SC1091
  . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

# 4. Link the config to ~/.config/nix-darwin
if [ ! -e "$CONFIG_LINK" ]; then
  info "Linking $CONFIG_LINK -> $FLAKE_DIR"
  mkdir -p "$HOME/.config"
  ln -s "$FLAKE_DIR" "$CONFIG_LINK"
fi

# 5. Pick the host
HOST="${1:-$(scutil --get LocalHostName)}"
HOST="$($NIX eval --raw "$FLAKE_DIR#darwinConfigurations" \
  --apply "c: if c ? \"$HOST\" then \"$HOST\" else \"default\"")"
info "Using host config: $HOST"

# 6. First activation. nix-darwin refuses to overwrite files the Nix installer
#    wrote to /etc, so move them out of the way (only before the first switch).
if ! command -v darwin-rebuild >/dev/null 2>&1; then
  for f in /etc/nix/nix.conf /etc/bashrc /etc/zshrc; do
    if [ -f "$f" ] && [ ! -L "$f" ]; then
      info "Moving $f to $f.before-nix-darwin"
      sudo mv "$f" "$f.before-nix-darwin"
    fi
  done
  sudo -H $NIX run nix-darwin/master#darwin-rebuild -- switch --flake "$FLAKE_DIR#$HOST"
else
  sudo -H darwin-rebuild switch --flake "$FLAKE_DIR#$HOST"
fi

info "Done. Open a new terminal to pick up the new environment."
