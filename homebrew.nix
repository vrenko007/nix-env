# Homebrew: GUI apps, App Store apps, and the few formulae nixpkgs lacks.
# WARNING: cleanup = "zap" uninstalls every formula, cask and App Store app
# that is not listed here. Add an app here before (or right after) installing it.
{ lib, ... }:
let
  # Apps that were first installed by hand. `force` lets Homebrew take over the
  # existing copy in /Applications instead of refusing to install; it only
  # matters on the first install and is harmless on a new Mac.
  adoptedCasks = [
    "affinity-designer"
    "affinity-photo"
    "affinity-publisher"
    "anydesk"
    "bambu-studio"
    "claude"
    "crossover"
    "curseforge"
    "discord"
    "epic-games"
    "figma"
    "fork"
    "google-chrome"
    "keka"
    "meetingbar"
    "notion"
    "obs"
    "postman"
    "raycast"
    "rex-app"
    "rocket"
    "slack"
    "steam"
    "whatsapp"
    "zed"
  ];
in
{
  nix-homebrew = {
    enable = true;
    enableRosetta = true;
    user = "vrenko";
    autoMigrate = true;
  };

  homebrew = {
    enable = true;
    onActivation = {
      # Off on purpose: when Homebrew auto-updates it restarts itself with a
      # reduced PATH, then can't find `mas` and reports every App Store app as
      # failed. `nix-up` runs `brew update` first instead.
      autoUpdate = false;
      upgrade = true;
      cleanup = "zap";
    };

    taps = [
      "felixherrmann/tap"
      "pointfreeco/tap"
    ];

    brews = [
      "mas"
      # not in nixpkgs
      "fprobe"
      "felixherrmann/tap/swift-package-list"
      "pointfreeco/tap/pfw"
      # needs frequent updates, the nixpkgs pin lags
      "yt-dlp"
    ];

    casks = [
      "battle-net"
      "betterdisplay"
      "blender"
      "copilot-cli"
      "ghostty"
      "handbrake-app"
      "hiddenbar"
      "karabiner-elements"
      "macfuse"
      "microsoft-excel"
      "microsoft-powerpoint"
      "microsoft-word"
      "mounty"
      "ngrok"
      "obsidian"
      "qfinder-pro"
      "sf-symbols"
      "steelseries-gg"
      "tailscale-app"
      "transmission"
      "wifiman"
      "xcodes-app"
    ];

    extraConfig = lib.concatMapStrings (c: ''
      cask "${c}", trusted: true, args: { force: true }
    '') adoptedCasks;

    masApps = {
      "Infuse" = 1136220934;
      "Keynote" = 361285480;
      "Numbers" = 361304891;
      "Pages" = 361309726;
      "TestFlight" = 899247664;
      "WireGuard" = 1451685025;
    };
  };
}
