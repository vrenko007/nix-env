# nix-env

macOS system configuration: nix-darwin + home-manager + Homebrew.

| File | Holds |
|---|---|
| `flake.nix` | Inputs and the `mbp` system |
| `darwin.nix` | System settings, macOS preferences, system packages |
| `homebrew.nix` | Casks, App Store apps, formulae missing from nixpkgs |
| `home.nix` | Shell (zsh, prompt), git, command-line tools |
| `p10k.zsh` | Powerlevel10k prompt look |

## New Mac

The config assumes the user is `vrenko` and the repo lives at `~/nix`.

1. Sign in to the App Store (needed for the `masApps` list).
2. Install the Xcode command line tools and Rosetta:
   ```
   xcode-select --install
   softwareupdate --install-rosetta --agree-to-license
   ```
3. Install Nix: https://nixos.org/download
4. Clone over HTTPS (no SSH key needed yet) and apply:
   ```
   git clone https://github.com/vrenko007/nix-env.git ~/nix
   sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin -- switch --flake ~/nix#mbp
   ```
   The first run creates two SSH keys if they are missing and prints the public halves:
   `id_ed25519` (add to GitHub and everything else) and `id_rsa` (add to Azure DevOps,
   which only accepts RSA). Then switch this repo to SSH:
   ```
   cat ~/.ssh/id_ed25519.pub ~/.ssh/id_rsa.pub
   git -C ~/nix remote set-url origin git@github.com:vrenko007/nix-env.git
   ```
5. Restore by hand (secrets, never in this repo): any old SSH keys you still need, the GPG signing key
   (`gpg --import`), 1Password.
   Private SSH hosts (home servers and the like) go in `~/.ssh/config.local`.
   WireGuard: the tunnel config is `wireguard.conf` in iCloud Drive (it holds a
   private key, so it is not in this repo). Open the WireGuard app and use
   "Import tunnel(s) from file".
   Then create `~/.config/git/identity` with your git identity:
   ```
   [user]
       name = Your Name
       email = you@example.com
       signingKey = <GPG key fingerprint>
   [commit]
       gpgSign = true
   ```
6. In the terminal app, set the font to `MesloLGS NF`.

## Day to day

```
sudo darwin-rebuild switch --flake ~/nix#mbp      # apply changes
nix-up                                            # update everything and apply
sudo darwin-rebuild switch --rollback             # undo the last switch
```

A background job checks for updates every Monday at 10:00. When there are any it
shows a notification, and new terminals print a reminder until you run `nix-up`.

`homebrew.nix` uses `cleanup = "zap"`: any formula, cask or App Store app that
Homebrew knows about and is not listed there gets uninstalled on the next switch.
