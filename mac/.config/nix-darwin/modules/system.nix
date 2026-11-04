# Nix, user and macOS settings shared by all hosts.
# Everything is set with mkDefault, so a host file can override any value
# directly, e.g. `system.defaults.dock.autohide = false;`.
{
  config,
  lib,
  self,
  ...
}:
let
  cfg = config.dotfiles;
  inherit (lib)
    mkDefault
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;
in
{
  options.dotfiles = {
    username = mkOption {
      type = types.str;
      example = "lebel";
      description = "Primary macOS user (owner of Homebrew and the user defaults).";
    };

    loginwindowText = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "Leon E";
      description = "Text shown on the login window.";
    };

    determinateNix = mkEnableOption "Determinate Nix, which manages the Nix daemon instead of nix-darwin";
  };

  config = {
    nix = mkMerge [
      { enable = !cfg.determinateNix; }
      (mkIf (!cfg.determinateNix) {
        settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
        optimise.automatic = mkDefault true;
        gc = {
          automatic = mkDefault true;
          interval = mkDefault {
            Weekday = 0;
            Hour = 3;
            Minute = 0;
          };
          options = mkDefault "--delete-older-than 30d";
        };
      })
    ];

    nixpkgs.hostPlatform = mkDefault "aarch64-darwin";

    # Software comes from Homebrew wherever possible (see ./homebrew.nix).
    # Only add nix packages for things brew can't provide.
    # Search with: $ nix search nixpkgs <name>
    environment.systemPackages = [ ];

    system.primaryUser = cfg.username;
    users.users.${cfg.username}.home = mkDefault "/Users/${cfg.username}";

    system.configurationRevision = self.rev or self.dirtyRev or null;
    # Used for backwards compatibility, please read the changelog before changing.
    # $ darwin-rebuild changelog
    system.stateVersion = 6;

    programs.zsh.enable = true;

    security.pam.services.sudo_local = {
      touchIdAuth = mkDefault true;
      reattach = mkDefault true; # make Touch ID work inside tmux
    };

    system.defaults = {
      NSGlobalDomain = mkDefault {
        AppleInterfaceStyle = "Dark";
        AppleShowAllExtensions = true;
        InitialKeyRepeat = 15;
        KeyRepeat = 2;
      };
      finder = mkDefault {
        AppleShowAllExtensions = true;
        FXPreferredViewStyle = "clmv";
        ShowPathbar = true;
        ShowStatusBar = true;
      };
      loginwindow.LoginwindowText = mkIf (cfg.loginwindowText != null) cfg.loginwindowText;
      screencapture.location = mkDefault "~/Pictures/screenshots";
      screensaver.askForPasswordDelay = mkDefault 10;
      dock = mkDefault {
        tilesize = 36;
        autohide = true;
        show-recents = false;
        mru-spaces = false; # keep spaces in a stable order (needed for AeroSpace)
      };
    };
  };
}
