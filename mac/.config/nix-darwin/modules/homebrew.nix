# Homebrew is the main source of software.
#
# Packages are bundled into groups. Every group becomes an option
# `dotfiles.homebrew.groups.<name>` (on/off) that hosts can toggle.
#
# Customize per host:
#   dotfiles.homebrew.groups.infra = false;    # drop a whole group
#   dotfiles.homebrew.exclude = [ "postman" ];  # drop single brews/casks
#   homebrew.casks = [ "slack" ];               # add extra packages (lists are merged)
#
# Packages installed manually (`brew install ...`) are kept, because
# cleanup defaults to "none". Set `dotfiles.homebrew.cleanup = "zap"` for a
# fully declarative setup.
{ config, lib, ... }:
let
  cfg = config.dotfiles.homebrew;
  inherit (lib)
    attrNames
    concatMap
    filter
    foldl'
    mapAttrs
    mkDefault
    mkOption
    types
    ;

  groups = {
    cli = {
      description = "Shell and terminal tools";
      brews = [
        "atuin"
        "eza"
        "fastfetch"
        "fd"
        "fzf"
        "htop"
        "jq"
        "powerlevel10k"
        "ripgrep"
        "starship"
        "tree"
        "zoxide"
        "zsh-autosuggestions"
        "zsh-syntax-highlighting"
      ];
    };

    editor = {
      description = "Neovim and its tooling";
      brews = [
        "lua"
        "neovim"
        "tree-sitter-cli"
      ];
    };

    dev = {
      description = "Languages, build tools and developer apps";
      brews = [
        "biome"
        "bun"
        "coursier"
        "fnm"
        "gh"
        "go"
        "goreleaser"
        "imagemagick"
        "lazydocker"
        "lazygit"
        "node"
        "pnpm"
        "task"
      ];
      casks = [
        "cyberduck"
        "dbeaver-community"
        "ghostty"
        "intellij-idea"
        "postman"
        "rancher" # Rancher Desktop, replaces docker-desktop
        "visual-studio-code"
        "wireshark-app"
      ];
    };

    infra = {
      description = "Kubernetes and secrets tooling";
      taps = [
        "derailed/k9s"
        "hashicorp/tap"
      ];
      brews = [
        "derailed/k9s/k9s"
        "hashicorp/tap/vault"
      ];
    };

    ai = {
      description = "AI coding assistants";
      taps = [ "anomalyco/tap" ];
      brews = [
        "anomalyco/tap/opencode-v2"
        "herdr"
        "opencode"
      ];
      casks = [ "claude-code" ];
    };

    misc = {
      description = "Smaller tools from third-party taps";
      taps = [
        "dough654/omachy"
        "sazardev/shiki"
      ];
      brews = [
        "dough654/omachy/omachy"
        "sazardev/shiki/shiki"
        "todoist-cli"
      ];
    };

    browsers = {
      description = "Web browsers";
      casks = [
        "google-chrome"
        "google-chrome@dev"
        "zen"
      ];
    };

    productivity = {
      description = "Notes, tasks, design and documents";
      casks = [
        "adobe-acrobat-reader"
        "figma"
        "obsidian"
        "raycast"
        "todoist-app"
      ];
    };

    security = {
      description = "Password managers";
      casks = [
        "bitwarden"
        "keepassxc"
      ];
    };

    media = {
      description = "Music and video (iMovie needs an Apple ID signed in to the App Store)";
      brews = [ "mas" ];
      casks = [ "spotify" ];
      masApps = {
        iMovie = 408981434;
      };
    };

    fonts = {
      description = "Nerd fonts";
      casks = [ "font-hack-nerd-font" ];
    };

    windowManager = {
      description = "AeroSpace tiling WM, SketchyBar and skhd (configs live in this repo)";
      default = false;
      taps = [
        "nikitabobko/tap"
        "FelixKratz/formulae"
        "koekeishiya/formulae"
      ];
      brews = [
        "FelixKratz/formulae/sketchybar"
        "koekeishiya/formulae/skhd"
      ];
      casks = [
        "nikitabobko/tap/aerospace"
        "font-sketchybar-app-font"
      ];
    };
  };

  enabled = filter (name: cfg.groups.${name}) (attrNames groups);
  collect = attr: concatMap (name: groups.${name}.${attr} or [ ]) enabled;
  notExcluded = pkg: !(builtins.elem pkg cfg.exclude);
in
{
  options.dotfiles.homebrew = {
    groups = mapAttrs (
      name: group:
      mkOption {
        type = types.bool;
        default = group.default or true;
        description = "Install the `${name}` group: ${group.description}.";
      }
    ) groups;

    exclude = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [
        "postman"
        "google-chrome@dev"
      ];
      description = "Brews and casks to leave out, even if their group is enabled.";
    };

    cleanup = mkOption {
      type = types.enum [
        "none"
        "check"
        "uninstall"
        "zap"
      ];
      default = "none";
      description = ''
        What happens to Homebrew packages that are not in this config:
        "none" keeps manual installs, "zap" removes them including app data.
      '';
    };
  };

  config = {
    nix-homebrew = {
      enable = true;
      user = config.dotfiles.username;
      autoMigrate = true; # take over an already installed Homebrew
      mutableTaps = true; # allow `brew tap` outside of this config
    };

    homebrew = {
      enable = true;
      global.brewfile = true;
      onActivation = {
        autoUpdate = mkDefault true;
        upgrade = mkDefault true;
        cleanup = cfg.cleanup;
      };

      taps = collect "taps";
      brews = filter notExcluded (collect "brews");
      casks = filter notExcluded (collect "casks");
      masApps = foldl' (acc: name: acc // (groups.${name}.masApps or { })) { } enabled;
    };
  };
}
