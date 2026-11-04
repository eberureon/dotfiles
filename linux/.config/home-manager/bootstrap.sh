#!/usr/bin/env bash
# Set up any Linux distro with this Home Manager config.
#
# Safe to run again: every step is skipped when it's already done.
set -euo pipefail

FLAKE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_LINK="$HOME/.config/home-manager"
NIX="nix --extra-experimental-features nix-command --extra-experimental-features flakes"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

# 1. Nix. Fedora's package works with SELinux enforcing, so prefer it there.
if ! command -v nix >/dev/null 2>&1; then
  if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
    :
  elif command -v dnf >/dev/null 2>&1; then
    info "Installing Nix with dnf"
    sudo dnf install -y nix nix-daemon
    sudo systemctl enable --now nix-daemon.service
  else
    info "Installing Nix"
    sh <(curl -L https://nixos.org/nix/install) --daemon --yes
  fi
  if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
    # shellcheck disable=SC1091
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
  fi
fi

# 2. Link the config to ~/.config/home-manager
if [ ! -e "$CONFIG_LINK" ]; then
  info "Linking $CONFIG_LINK -> $FLAKE_DIR"
  mkdir -p "$HOME/.config"
  ln -s "$FLAKE_DIR" "$CONFIG_LINK"
fi

# 3. Activate. Files that would be replaced are kept as *.before-home-manager.
info "Activating Home Manager"
$NIX run home-manager/master -- switch -b before-home-manager --flake "$FLAKE_DIR"

# 4. GPU drivers for Nix packages, links /run/opengl-driver
if [ ! -e /run/opengl-driver ]; then
  info "Setting up GPU drivers"
  sudo "$(readlink -f "$HOME/.nix-profile/bin/non-nixos-gpu-setup")"
fi

info "Done. Log out and back in to pick up the new environment."
