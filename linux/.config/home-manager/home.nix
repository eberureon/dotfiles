# Packages for any Linux distro. Daemons and anything needing root stay with
# the distro's package manager, see "Linux" in the README.
# Search for packages with: $ nix search nixpkgs <name>
{ inputs, pkgs, ... }:
{
  home = {
    username = "leonebel";
    homeDirectory = "/home/leonebel";
    # Used for backwards compatibility, please read the changelog before changing.
    stateVersion = "26.05";
  };

  programs.home-manager.enable = true;

  # App menu entries and GPU drivers for Nix packages on a non-NixOS system
  targets.genericLinux.enable = true;

  nix = {
    package = pkgs.nix;
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    # CLI
    eza
    fastfetch
    fzf
    jq
    lazygit
    neovim
    ripgrep
    vim
    zoxide

    # Development
    biome
    docker-compose
    fnm
    ninja
    nodejs
    # Remove once nixpkgs has the fix: https://github.com/NixOS/nixpkgs/pull/582675
    # This hash only fits opencode 2.2.5.
    (opencode.overrideAttrs (old: {
      node_modules = old.node_modules.overrideAttrs {
        outputHash = "sha256-prx9dX7kUvs/E3zopkaPk5LXh3xJAy5sZeum/W8L7cA=";
      };
    }))
    uv
    zig

    # Editors and developer apps
    ghostty
    insomnia
    jetbrains.idea
    vscode
    zed-editor

    # Browsers and communication
    chromium
    firefox
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
    thunderbird
    zoom-us

    # Security
    bitwarden-desktop
    yubioath-flutter

    # Media
    gimp
    spotify
    vlc

    # Fonts
    meslo-lgs-nf # used by ~/.config/ghostty/config
    nerd-fonts.symbols-only
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    open-sans
  ];
}
