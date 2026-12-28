{ config, pkgs, ... }:
let
  graphical = with pkgs;
    [
      # Browser
      firefox
      google-chrome
      chromium

      # Communications
      vesktop
      slack
      thunderbird # Email client

      # Development
      code-cursor

      # Media
      spotify
      tidal-hifi
      vlc
      feh
      qbittorrent
      gimp

      # VPN
      protonvpn-gui

      # Desktop utilities
      pavucontrol # Sound control
      filezilla # (S)FTP Client
      nwg-displays # Monitor management

      # Remote session
      moonlight-qt # Streaming client

      libreoffice

      # Password management
      bitwarden-desktop

    ] ++ (lib.optionals (config.gaming) [ prismlauncher ]);
in {

  home.packages = with pkgs;
    [

      # VPN
      protonvpn-gui

      # CLI utilities
      wget # File downloading
      curl # File downloading
      yazi # File exploration
      xsel # Clipboard manager
      tree # Tree-like file display
      htop # Task Manager
      # Better Task Manager; ROCm SMI enables the AMD GPU panel
      (if config.remote then btop else btop.override { rocmSupport = true; })
      nvtopPackages.amd # GPU task manager
      zip # ZIP creation
      unzip # ZIP decompression
      ripgrep # Supercharged grep
      fzf # Fuzzy finder
      fd # Find but good
      bat # Super cat with syntax highlighting
      comma # Run program from nixpkgs without installing
      hyfetch # neofetch fork
      onefetch # neofetch for git repos
      gdu # Disk usage explorer
      cht-sh # Cheat sheets
      pamixer # PulseAudio mixer
      playerctl # Media player control
      sshfs # mount a remote ssh directory locally
      p7zip
      file
      man-pages
      man-pages-posix
      wl-clipboard

      # Coding agent, also wanted on the servers
      claude-code

      # Fonts
      victor-mono
      hack-font
      jetbrains-mono
      fantasque-sans-mono
      font-awesome

      # Humorous
      lolcat
    ] ++ (lib.optionals (!config.remote) graphical)
    ++ (lib.optionals config.sync [ syncthing ])
    ++ builtins.filter lib.attrsets.isDerivation (builtins.attrValues pkgs.nerd-fonts);


  # Media controls daemon
  services.playerctld = {
    enable = !config.remote;
    package = pkgs.playerctl;
  };

  # Add paths to $PATH
  home.sessionPath = [ "$HOME/.local/bin" ];

  home.sessionVariables = {
    SHELL = "fish";
    EDITOR = "nvim";

    # Add a variable to indicate this config is active
    HM_CONFIG_ACTIVE = "1";
  };

  # Enables KDEConnect
  services.kdeconnect.enable = !config.remote;

  # Enable fontconfig
  fonts.fontconfig.enable = true;

  # Enable direnv and nix-direnv
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Audio effects for better sound
  # NOTE: Might wanna run the following command:
  # `bash -c "$(curl -fsSL https://raw.githubusercontent.com/JackHack96/PulseEffects-Presets/master/install.sh)"`
  # to grab some presets.
  services.easyeffects = {
    enable = !config.remote;
    # Tuned for the laptop speakers
    preset = pkgs.lib.mkIf config.thinkpad "Laptop";
  };

  imports = [
    # Terminal
    ./kitty

    # Window manager
    ./hyprland

    # Bar

    # App menu
    ./wofi

    # Notification daemon
    ./mako

    # Shells
    ./fish

    # Editors
    ./nvim
    ./helix

    # Tools
    ./git
    ./tmux
    ./rollercoaster # Claude Code agents on nodes

    ./gaming

    # Media player
    ./mpv

    ./stockly

    # Screen region OCR
    ./ocr

    ./systemd

    ./waybar
  ];

}
