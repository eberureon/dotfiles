# Dotfiles
Some Essential Configuration Files

### Get specific file from a repository
```curl -LJO https://raw.githubusercontent.com/<REPO SPECIFIC URL>```

## Nix Setup

The macOS system is managed declaratively with [nix-darwin](https://github.com/nix-darwin/nix-darwin)
and installs almost all software through Homebrew. Everything lives in
[`mac/.config/nix-darwin`](mac/.config/nix-darwin):

```
nix-darwin/
├── flake.nix          # inputs + list of hosts
├── bootstrap.sh       # one-shot setup for a fresh Mac
├── modules/
│   ├── system.nix     # nix settings, user, macOS defaults
│   └── homebrew.nix   # package groups (brews, casks, App Store apps)
└── hosts/
    ├── default.nix            # generic config, used for any new Mac
    ├── leons-macbook-pro.nix  # private Mac
    └── mac001434.nix          # work Mac
```

### macOS

#### New Mac in one command

```sh
git clone <this repo> ~/Documents/workspace/private/dotfiles
~/Documents/workspace/private/dotfiles/mac/.config/nix-darwin/bootstrap.sh          # or: bootstrap.sh <host>
```

The script can be run again safely. It:

1. installs the Xcode Command Line Tools (rerun the script once their installer has finished),
2. installs Homebrew and Nix (official multi-user installer) if they are missing,
3. links the config to `~/.config/nix-darwin`,
4. picks the host config matching the Mac's `LocalHostName`, or `default` if there is none,
5. moves the `/etc` files the Nix installer wrote aside (`*.before-nix-darwin`) and runs the first
   `darwin-rebuild switch`.

> Using the [Determinate Nix installer](https://determinate.systems/nix-installer/) instead?
> Set `dotfiles.determinateNix = true;` in the host file, because Determinate manages the Nix daemon itself.

**Apps that are already installed** (anything not installed through brew) make `brew bundle` fail with
"already an App at ...". Adopt them once:
```sh
brew install --cask --adopt google-chrome visual-studio-code keepassxc   # etc.
```

#### Manual setup

```sh
xcode-select --install
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
sh <(curl -L https://nixos.org/nix/install) --daemon
ln -s "$PWD/mac/.config/nix-darwin" ~/.config/nix-darwin
sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/.config/nix-darwin#default
```

#### Customize

A host file only states what differs from the defaults. All options are documented in
`modules/system.nix` and `modules/homebrew.nix`.

```nix
# hosts/my-new-mac.nix
{
  imports = [ ./default.nix ];

  dotfiles = {
    username = "leon";
    homebrew.groups.windowManager = true;   # turn package groups on/off
    homebrew.groups.infra = false;
    homebrew.exclude = [ "postman" ];       # drop single packages
    homebrew.cleanup = "zap";               # optional: remove everything not listed
  };

  homebrew.casks = [ "slack" ];             # extra packages, merged with the groups
  system.defaults.dock.autohide = false;    # any nix-darwin option can be overridden
}
```

Then register it in `flake.nix` (the name must match `scutil --get LocalHostName`) and `git add` the
file, since flakes only see files git knows about:
```nix
"My-New-Mac" = mkDarwin ./hosts/my-new-mac.nix;
```

Package groups: `cli`, `editor`, `dev`, `infra`, `ai`, `misc`, `browsers`, `productivity`, `security`,
`media`, `fonts` (all on by default) and `windowManager` (off by default).

#### Installing software outside the config

The config doesn't stop you from installing things by hand. Homebrew cleanup defaults to `"none"`
and taps are mutable, so anything you install manually is kept across rebuilds:

```sh
brew install <formula>          # also: brew install --cask <app>, brew tap <user/repo>
nix profile install nixpkgs#<pkg>
nix shell nixpkgs#<pkg>         # temporary, nothing is installed
```

Things you want on every Mac belong in a group in `modules/homebrew.nix`, and things for one machine
belong in its host file. `brew leaves` and `brew list --cask` show what you installed manually.

#### Daily usage

Without `#<host>`, `darwin-rebuild` uses the Mac's `LocalHostName`. Macs on the generic config need
`--flake ~/.config/nix-darwin#default`.

```sh
# apply changes
sudo darwin-rebuild switch --flake ~/.config/nix-darwin

# only build / check, without activating
darwin-rebuild build --flake ~/.config/nix-darwin
nix flake check ~/.config/nix-darwin

# update inputs (nixpkgs, nix-darwin, nix-homebrew) and apply
nix flake update --flake ~/.config/nix-darwin
sudo darwin-rebuild switch --flake ~/.config/nix-darwin

# format the flake
nix fmt ~/.config/nix-darwin

# roll back to the previous generation
sudo darwin-rebuild --rollback
```

### Linux

1. **Install Nix** (multi-user / daemon mode, needs `systemd` and `sudo`)
   ```sh
   sh <(curl -L https://nixos.org/nix/install) --daemon
   ```
   Arch Linux: `sudo pacman -S nix && sudo systemctl enable --now nix-daemon.service`,
   then add your user to the `nix-users` group.
2. **Enable flakes**
   ```sh
   mkdir -p ~/.config/nix
   echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf
   ```
3. **Install packages**
   ```sh
   nix profile install nixpkgs#neovim nixpkgs#ripgrep   # imperative
   nix shell nixpkgs#htop                              # temporary shell
   ```
   For a declarative user setup (like nix-darwin on the Mac) use
   [Home Manager](https://nix-community.github.io/home-manager/):
   ```sh
   nix run home-manager/master -- init --switch
   ```

### Windows

Nix doesn't run natively on Windows, it runs inside **WSL2**.

1. **Install WSL2** (PowerShell as Administrator, then reboot)
   ```powershell
   wsl --install -d Ubuntu
   ```
2. **Enable systemd** in the distro, required for the Nix daemon. Add to `/etc/wsl.conf`:
   ```ini
   [boot]
   systemd=true
   ```
   Then run `wsl --shutdown` in PowerShell and start Ubuntu again.
3. **Follow the [Linux](#linux) steps** inside the WSL shell.

> Alternative: [NixOS-WSL](https://github.com/nix-community/NixOS-WSL) gives you a full NixOS
> system inside WSL, configured with a flake just like nix-darwin.

### Uninstall

- **macOS:** `sudo darwin-uninstaller`, then follow the
  [Nix uninstall guide](https://nix.dev/manual/nix/latest/installation/uninstall.html#macos)
  (or `/nix/nix-installer uninstall` for Determinate).
- **Linux / WSL:** follow the
  [Nix uninstall guide](https://nix.dev/manual/nix/latest/installation/uninstall.html#linux).

## Software not installed via Homebrew

These apps are installed on the Macs but deliberately **not** managed by Homebrew.

### IT-managed (work Mac `MAC001434`, installed via MDM/Jamf)

Keep these out of the flake, managing them with brew conflicts with the company's device management.

- Microsoft Excel, Word, PowerPoint, Outlook, OneNote
- Microsoft Teams
- ...

### Mac App Store (installed via `mas`, declared in `homebrew.masApps`)

- iMovie

### Built into macOS / created by other apps

- Safari (part of macOS)
- Claude Code URL Handler (created by Claude Code)
- Chrome Apps (Chrome PWAs, created by Google Chrome)

### Window management (configs in this repo, opt-in via `dotfiles.homebrew.groups.windowManager = true`)

- AeroSpace (`nikitabobko/tap/aerospace`)
- SketchyBar (`FelixKratz/formulae/sketchybar`, `font-sketchybar-app-font`)
- skhd (`koekeishiya/formulae/skhd`)
