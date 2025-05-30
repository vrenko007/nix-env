{
  description = "Vrenko's Darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    mac-app-util.url = "github:hraban/mac-app-util";
    nix-homebrew.url = "git+https://github.com/zhaofengli/nix-homebrew?ref=refs/pull/71/merge";
  };

  outputs = inputs@{
    self,
    nix-darwin,
    nixpkgs,
    mac-app-util,
    nix-homebrew
  }:
  let
    configuration = { pkgs, config, ... }: {

      nixpkgs.config = {
        allowUnfree = true;
        permittedInsecurePackages = [
          "openssl-1.1.1w"
        ];
      };

      # List packages installed in system profile. To search by name, run:
      # $ nix-env -qaP | grep wget
      environment.systemPackages = [
        pkgs.vim
        pkgs.azure-cli
        pkgs.automake
        pkgs.coreutils
        pkgs.git
        pkgs.gnupg
        pkgs.ntfs3g
        pkgs.libtool
        pkgs.pkgconf
        pkgs.python3Full
        pkgs.rename
        pkgs.wget
        pkgs.zlib
        pkgs.volta
        pkgs.kitty
        pkgs.zulu23
        pkgs.openssl_1_1
        pkgs.ruby
      ];

      fonts.packages = [
        pkgs.nerd-fonts.jetbrains-mono
      ];

      homebrew = {
        enable = true;
        brews = [
          "mas"
        ];
        casks = [
          "handbrake"
          "macfuse"
          "transmission"
          "xcodes"
          "hiddenbar"
          "mounty"
          "kitty"
          "betterdisplay"
        ];
        masApps = {
          "Tailscale" = 1475387142;
          "Slack" = 803453959;
        };
        onActivation = {
          autoUpdate = true;
          cleanup = "zap";
          upgrade = true;
        };
      };

      security.pam.enableSudoTouchIdAuth = true;

      environment.variables = {
        JAVA_HOME = "${pkgs.zulu23}/zulu-23.jdk/Contents/Home";
      };

      # Necessary for using flakes on this system.
      nix.settings.experimental-features = "nix-command flakes";

      # Enable alternative shell support in nix-darwin.
      # programs.fish.enable = true;

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 6;

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";
    };
  in
  {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#mbp
    darwinConfigurations."mbp" = nix-darwin.lib.darwinSystem {
      modules = [
        mac-app-util.darwinModules.default
        configuration
        nix-homebrew.darwinModules.nix-homebrew
        {
          nix-homebrew = {
            # Install Homebrew under the default prefix
            enable = true;

            # Apple Silicon Only: Also install Homebrew under the default Intel prefix for Rosetta 2
            enableRosetta = true;

            # User owning the Homebrew prefix
            user = "vrenko";

            # Automatically migrate existing Homebrew installations
            autoMigrate = true;
          };
        }
      ];
    };

    darwinPackages = self.darwinConfigurations."mbp".pkgs;
  };
}
