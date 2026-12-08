# User-level config (home-manager): shell and command-line tools.
{ pkgs, lib, config, ... }:
let
  switchCmd = "sudo darwin-rebuild switch --flake ~/nix#mbp";
  updateMarker = "${config.home.homeDirectory}/.cache/nix-update-available";

  # Weekly: looks for newer flake inputs without touching the repo. If there
  # are any, shows a notification and leaves a note that new terminals print.
  updateCheck = pkgs.writeShellScript "nix-update-check" ''
    set -eu
    tmp=$(/usr/bin/mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    cp "$HOME/nix/flake.nix" "$HOME/nix/flake.lock" "$tmp/"
    updated=$(cd "$tmp" && /run/current-system/sw/bin/nix flake update 2>&1 \
      | /usr/bin/sed -n "s/.*Updated input '\([^'/]*\)'.*/\1/p" | /usr/bin/sort -u | /usr/bin/paste -sd, -)
    if [ -n "$updated" ]; then
      mkdir -p "$(dirname "${updateMarker}")"
      echo "Nix updates available ($updated). Run: nix-up" > "${updateMarker}"
      /usr/bin/osascript -e "display notification \"Run nix-up in a terminal ($updated)\" with title \"Nix updates available\""
    else
      rm -f "${updateMarker}"
    fi
  '';
in
{
  home.stateVersion = "26.05";

  programs.zsh = {
    enable = true;
    autocd = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    historySubstringSearch = {
      enable = true;
      searchUpKey = [ "^[[A" "^[OA" ];
      searchDownKey = [ "^[[B" "^[OB" ];
    };
    history = {
      size = 50000;
      save = 50000;
      ignoreAllDups = true;
      ignoreSpace = true;
    };
    # login-shell setup that used to live in ~/.zprofile
    profileExtra = ''
      eval "$(/opt/homebrew/bin/brew shellenv)"
      [[ -f ~/.swiftly/env.sh ]] && . ~/.swiftly/env.sh
    '';
    shellAliases = {
      # update everything and apply; the scheduled check tells you when to run it
      nix-up = "brew update && nix flake update --flake ~/nix && ${switchCmd} && rm -f ${updateMarker}";
      cat = "bat -pp"; # plain highlighted output; use `bat` for line numbers + pager
      grep = "grep --color=auto";
      tree = "eza --tree";
    };
    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];
    initContent = lib.mkMerge [
      # pending-update note; printed before the instant prompt so p10k doesn't complain
      (lib.mkOrder 400 ''
        [[ -f ${updateMarker} ]] && cat ${updateMarker}
      '')
      # must stay at the very top of .zshrc
      (lib.mkOrder 500 ''
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      ''
        # completion: arrow-key menu, case-insensitive, colored like ls
        zstyle ':completion:*' menu select
        zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
        zstyle ':completion:*' list-colors ""

        # prompt look. To change it: run `p10k configure`, then
        # cp ~/.p10k.zsh ~/nix/p10k.zsh and rebuild.
        source ${./p10k.zsh}
      ''
    ];
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.volta/bin" # node/npm shims; volta itself comes from darwin.nix
  ];

  home.sessionVariables.VOLTA_HOME = "$HOME/.volta";

  programs.git = {
    enable = true;
    lfs.enable = true;
    ignores = [ "**/.claude/settings.local.json" ];
    # Name, email and signing key live outside this public repo, in a file
    # created by hand on each machine (see README).
    includes = [ { path = "~/.config/git/identity"; } ];
  };

  # First run on a new Mac: create any missing SSH key and print its public half
  # so it can be added to the services. Never touches an existing key.
  # No passphrase (activation can't prompt); add one with `ssh-keygen -p -f <key>`.
  #   id_ed25519  everything (GitHub, Gitea, servers)
  #   id_rsa      Azure DevOps, which only accepts RSA
  home.activation.sshKeys = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p -m 700 "$HOME/.ssh"
    for spec in "ed25519 256" "rsa 4096"; do
      set -- $spec
      key="$HOME/.ssh/id_$1"
      if [ ! -e "$key" ]; then
        run /usr/bin/ssh-keygen -q -t "$1" -b "$2" -N "" -C "$(/usr/sbin/scutil --get LocalHostName)" -f "$key"
        echo "New SSH key $key created. Add this public key to the services that need it:"
        run cat "$key.pub"
      fi
    done
  '';

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [
      "~/.ssh/config.local" # private hosts, kept out of this public repo
    ];
    settings = {
      # Azure DevOps only accepts RSA, and must not be offered other keys first
      "ssh.dev.azure.com vs-ssh.visualstudio.com" = {
        IdentityFile = "~/.ssh/id_rsa";
        IdentitiesOnly = true;
      };
      "*" = lib.hm.dag.entryAfter [ "ssh.dev.azure.com vs-ssh.visualstudio.com" ] {
        AddKeysToAgent = "yes";
        IdentityFile = [
          "~/.ssh/id_ed25519"
          "~/.ssh/id_rsa"
        ];
      };
    };
  };

  launchd.agents.nix-update-check = {
    enable = true;
    config = {
      ProgramArguments = [ "${updateCheck}" ];
      StartCalendarInterval = [ { Weekday = 1; Hour = 10; Minute = 0; } ]; # Mondays 10:00; runs on wake if missed
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/nix-update-check.log";
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/nix-update-check.log";
    };
  };

  home.packages = [ pkgs.claude-code ];

  programs.fzf.enable = true; # Ctrl-R history, Ctrl-T files, Alt-C cd
  programs.zoxide.enable = true; # z <part-of-dir-name>
  programs.bat.enable = true;
  programs.eza = {
    enable = true; # provides ls, ll, la, lt aliases
    icons = "auto";
    git = true;
    extraOptions = [ "--group-directories-first" ];
  };
}
