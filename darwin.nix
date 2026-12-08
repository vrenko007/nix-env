# System-level settings and packages.
{ pkgs, self, ... }:
let
  jdk = "${pkgs.zulu}/Library/Java/JavaVirtualMachines/zulu-21.jdk";
in
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = "nix-command flakes";

  system.primaryUser = "vrenko";
  users.users.vrenko.home = "/Users/vrenko";

  security.pam.services.sudo_local.touchIdAuth = true;

  # home-manager runs compinit for the user shell; don't run it twice
  programs.zsh.enableCompletion = false;

  fonts.packages = [
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.meslo-lgs-nf # the font the powerlevel10k prompt expects
  ];

  # macOS preferences (captured from this machine, December 2026)
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleShowAllExtensions = true;
      NSAutomaticSpellingCorrectionEnabled = false;
    };
    dock = {
      tilesize = 54;
      show-recents = false;
      mru-spaces = false; # don't reorder Spaces by recent use
    };
    finder.FXPreferredViewStyle = "clmv"; # column view
    trackpad.Clicking = true; # tap to click
    # Fork (git client): the SSH keys it loads. Quit Fork before switching,
    # or it writes its old list back on exit.
    CustomUserPreferences."com.DanPristupov.Fork".sshKeys = [
      "/Users/vrenko/.ssh/id_ed25519"
      "/Users/vrenko/.ssh/id_rsa"
    ];
  };

  # Search for packages: nix search nixpkgs <name>
  environment.systemPackages = with pkgs; [
    # basics
    coreutils
    git
    git-lfs
    gnupg
    rename
    vim
    wget
    yq-go

    # build tooling
    automake
    libtool
    pkgconf
    zlib

    # languages and runtimes
    python3
    ruby
    uv
    volta
    zulu

    # apple / mobile development
    fastlane
    lokalise2-cli
    tuist

    # network and infrastructure
    azure-cli
    bind
    cloudflared
    dig
    docker-client
    drill
    tea

    # media
    ffmpeg
    graphviz
    potrace

    # other
    beads
    ntfs3g
  ];

  environment.variables.JAVA_HOME = "${jdk}/Contents/Home";
  system.activationScripts.extraActivation.text = ''
    ln -sf "${jdk}" "/Library/Java/JavaVirtualMachines/"
  '';

  # Set Git commit hash for darwin-version.
  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;
}
