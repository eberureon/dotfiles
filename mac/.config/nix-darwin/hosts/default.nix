# Generic config for a fresh Mac. Copy this file to hosts/<hostname>.nix and
# register it in flake.nix to give a machine its own settings.
#
# All options: modules/system.nix and modules/homebrew.nix
{ lib, ... }:
{
  dotfiles = {
    username = lib.mkDefault "lebel";
    loginwindowText = lib.mkDefault "Leon E";

    # determinateNix = true;            # when Nix was installed with the Determinate installer
    # homebrew.cleanup = "zap";         # remove everything that isn't listed here
    # homebrew.groups.windowManager = true;
    # homebrew.groups.infra = false;
    # homebrew.exclude = [ "google-chrome@dev" ];
  };

  # Extra packages for this machine only (merged with the groups)
  # homebrew.brews = [ ];
  # homebrew.casks = [ ];

  # Any nix-darwin option can be overridden, e.g.
  # system.defaults.dock.autohide = false;
  # nixpkgs.hostPlatform = "x86_64-darwin";   # Intel Mac
}
