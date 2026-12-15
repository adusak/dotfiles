{
  description = "Adik nix-darwin system flake";

  inputs = {
    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin.url = "github:catppuccin/nix";
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # komorebi-for-mac.url = "git+ssh://git@github.com/KomoCorp/komorebi-for-mac.git";
  };

  outputs =
    inputs@{
      self,
      nix-darwin,
      nixpkgs,
      home-manager,
      nix-homebrew,
      catppuccin,
      nixos-wsl,
      # komorebi-for-mac,
      ...
    }:
    let
      # Shared system-level configuration (packages, homebrew, fonts, etc.)
      configuration =
        { pkgs, username, ... }:
        {
          nix.enable = false;
          nixpkgs.config.allowUnfree = true;
          # Necessary for using flakes on this system.
          nix.settings.experimental-features = "nix-command flakes";
          # This is an example of an overelay that allows chaning the binary that gets installed
          nixpkgs.overlays = [
            # nixpkgs is still on 0.21.3, which floats Rex windows instead of tiling them
            # (https://github.com/nikitabobko/AeroSpace/issues/2427). Drop once it catches up.
            (final: prev: {
              aerospace = prev.aerospace.overrideAttrs rec {
                version = "0.22.1-Beta";
                src = prev.fetchzip {
                  url = "https://github.com/nikitabobko/AeroSpace/releases/download/v${version}/AeroSpace-v${version}.zip";
                  hash = "sha256-t41X97NUwa6KChmLSbnJz1TGHBY04s1eXlzJtFuod+U=";
                };
              };
            })
          ];

          environment.systemPackages = with pkgs; [
            fish
            fastfetch
            vim
            tmux
            nixfmt
            wishlist # ssh sessions manager
            aria2
            xcbeautify
            maccy
            neovim
            powershell
            ripgrep
            jankyborders
            # komorebi-full
            cmake
            clang
            lazyjj
            github-copilot-cli
            claude-code
          ];

          homebrew = {
            enable = true;
            onActivation = {
              autoUpdate = true;
              upgrade = true;
              cleanup = "zap";
            };

            brews = [
              "mole"
              "duck"
            ];
            casks = [
              "cursor"
              "anytype"
              "boop"
              "cyberduck"
              "db-browser-for-sqlite"
              "dbeaver-community"
              "element"
              "finetune"
              "font-sf-pro"
              "ghostty"
              "github-copilot-app"
              "iina"
              "jetbrains-toolbox"
              "klogg"
              "latest"
              "logi-options+"
              "macfuse"
              "marta"
              "microsoft-teams"
              "netnewswire"
              "numi"
              "omnidisksweeper"
              "orbstack"
              "qbittorrent"
              "qlmarkdown"
              "raycast"
              "spotify"
              "steam"
              "syntax-highlight"
              "telegram"
              "textmate"
              "visual-studio-code"
              "vscodium"
              "wezterm"
              "wireshark-app"
              "xcodes-app"
              "zed"
              "zen"
              "fork"
            ];
          };

          programs.fish.enable = true;
          users.users.${username} = {
            name = username;
            home = "/Users/${username}";
            shell = pkgs.fish;
          };

          environment.shells = [
            pkgs.bashInteractive
            pkgs.zsh
            pkgs.fish
          ];

          fonts.packages = with pkgs; [
            intel-one-mono
            fira-code
            nerd-fonts.fira-code
            nerd-fonts.space-mono
            mononoki
            nerd-fonts.mononoki
            monaspace
            jetbrains-mono
            nerd-fonts.jetbrains-mono
            # maple-mono
            # these are ginormous
            # noto-fonts
            # nerd-fonts.noto
            # nerd-fonts.monaspace
          ];

          security.pam.services.sudo_local.touchIdAuth = true;
          system.primaryUser = username;
          # Set Git commit hash for darwin-version.
          system.configurationRevision = self.rev or self.dirtyRev or null;

          # Used for backwards compatibility, please read the changelog before changing.
          # $ darwin-rebuild changelog
          system.stateVersion = 5;

          # The platform the configuration will be used on.
          nixpkgs.hostPlatform = "aarch64-darwin";
        };

      # Shared home-manager module set. Darwin-only modules (aerospace, sketchybar,
      # the ghostty shell-integration) are skipped on Linux. We gate on the
      # `isDarwin` specialArg rather than `pkgs.stdenv.isDarwin` because the
      # latter forces evaluation of `pkgs` while the module system is still
      # resolving `imports`, which causes infinite recursion.
      homeconfig =
        {
          lib,
          isDarwin,
          ...
        }:
        {
          imports = [
            ./modules/home.nix
            ./modules/shell.nix
            ./modules/editorconfig.nix
            ./modules/git.nix
            ./modules/mise.nix
            inputs.catppuccin.homeModules.catppuccin
            ./modules/catppuccin.nix
          ]
          ++ lib.optionals isDarwin [
            ./modules/terminal/ghostty.nix
            ./modules/aerospace/aerospace.nix
            ./modules/sketchybar/sketchybar.nix
          ];
        };

      # All known host configurations — used for fish completion
      allHostnames = [
        "workmac"
        "homemac"
        "worklaptop"
      ];

      # Helper: build a darwinSystem for a given hostname + username
      mkDarwinConfig =
        { hostname, username }:
        let
          isDarwin = true;
        in
        nix-darwin.lib.darwinSystem {
          specialArgs = {
            inherit
              hostname
              username
              allHostnames
              isDarwin
              ;
          };
          modules = [
            configuration
            ./darwin.nix
            nix-homebrew.darwinModules.nix-homebrew
            {
              nix-homebrew = {
                # Install Homebrew under the default prefix
                enable = true;
                # Apple Silicon Only: Also install Homebrew under the default Intel prefix for Rosetta 2
                enableRosetta = true;
                # User owning the Homebrew prefix
                user = username;
                # Automatically migrate existing Homebrew installations
                autoMigrate = true;
              };
            }
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "hmbak";
              home-manager.verbose = true;
              home-manager.extraSpecialArgs = {
                inherit
                  hostname
                  username
                  allHostnames
                  isDarwin
                  ;
              };
              home-manager.users.${username} = homeconfig;
            }
          ];
        };

      # Helper: build a NixOS system targeting WSL for a given hostname + username
      mkNixosWslConfig =
        { hostname, username }:
        let
          isDarwin = false;
        in
        nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit
              hostname
              username
              allHostnames
              isDarwin
              inputs
              ;
          };
          modules = [
            { nixpkgs.hostPlatform = "x86_64-linux"; }
            nixos-wsl.nixosModules.default
            ./nixos-wsl.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "hmbak";
              home-manager.verbose = true;
              home-manager.extraSpecialArgs = {
                inherit
                  hostname
                  username
                  allHostnames
                  isDarwin
                  ;
              };
              home-manager.users.${username} = homeconfig;
            }
          ];
        };
    in
    {
      darwinConfigurations.workmac = mkDarwinConfig {
        hostname = "workmac";
        username = "Adam.Melkus";
      };

      darwinConfigurations.homemac = mkDarwinConfig {
        hostname = "homemac";
        username = "adik";
      };

      # NixOS running inside WSL on the Windows work box.
      nixosConfigurations.worklaptop = mkNixosWslConfig {
        hostname = "worklaptop";
        username = "adammelkus";
      };
    };
}
