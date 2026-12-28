# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, lib, ... }:
let
catppuccin-grub = pkgs.fetchFromGitHub {
    owner = "catppuccin";
    repo = "grub";
    rev = "HEAD";
    sha256 = "jgM22pvCQvb0bjQQXoiqGMgScR9AgCK3OfDF5Ud+/mk=";
} + "/src/catppuccin-frappe-grub-theme";
catppuccin-plymouth = pkgs.catppuccin-plymouth.override { variant = "frappe"; };
in
{
  imports =
    [ # Include thm results of the hardware scan.
     ./hardware-configuration.nix
     ./modules
   ];

   services.rpcbind.enable = true; # needed for NFS

  # Bootloader.
  boot = {

    supportedFilesystems = [ "ntfs" "nfs" ];
    kernelModules = [ "kvm-amd" ];

    loader.efi.canTouchEfiVariables = true;
    loader.efi.efiSysMountPoint = "/boot";
    loader.grub = {
        enable = true;
        devices = [ "nodev" ];
        efiSupport = true;
        useOSProber = true;  
        theme = catppuccin-grub;
        # Chainload the first removable EFI loader found outside GRUB's own disk.
        extraEntries = ''
          menuentry "Boot from USB" --class usb {
            insmod part_gpt
            insmod part_msdos
            insmod fat
            insmod chain
            insmod regexp

            regexp --set=1:boot_disk '^\(([^,)]+)' "$cmdpath"

            for dev in (*); do
              regexp --set=1:part '^\((.*)\)$' "$dev"
              regexp --set=1:disk '^([^,]+)' "$part"
              if [ "$disk" != "$boot_disk" -a -f "($part)/EFI/BOOT/BOOTX64.EFI" ]; then
                set root="$part"
                chainloader /EFI/BOOT/BOOTX64.EFI
                boot
              fi
            done

            echo "No bootable USB drive found."
            sleep 5
          }
        '';
    };

    plymouth = {
        enable = true;
        themePackages = [ catppuccin-plymouth ];
        theme = "catppuccin-frappe";
    };

    consoleLogLevel = 0;
    kernelParams = [ "quiet" "udev.log_level=0" ];
  };

  swapDevices = lib.optionals (config.swapfile_gb != 0) [
    {
      device = "/var/lib/swapfile";
      size = config.swapfile_gb * 1024;
    }
  ];

  systemd.network.wait-online.enable = false;
  boot.initrd.systemd.network.wait-online.enable = false;


  # Set your time zone.
  time.timeZone = "Europe/Paris";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Configure X11 server
  services.xserver = lib.mkIf (!config.remote) {
    enable = true;
    xkb.layout = "us";
    xkb.variant = "";
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users =
    lib.mapAttrs
      (_: user: builtins.removeAttrs user [ "userConfig" ])
      config.userList;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Enable docker
  virtualisation.docker.enable = true;

  hardware = {
    graphics.enable = !config.remote;
    enableRedistributableFirmware = true;
  };

  nix = {
    package = pkgs.nixVersions.stable;
    extraOptions = ''
      experimental-features = nix-command flakes
      keep-outputs = true
      keep-derivations = true
      auto-optimise-store = true
      binary-caches = https://cache.nixos.org
      trusted-binary-caches = https://cache.nixos.org
    '';

  optimise.automatic = true;

  gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
};

  security.polkit.enable = true;

  programs.kdeconnect.enable = !config.remote;

  programs.fish.enable = true;
  users.defaultUserShell = pkgs.fish;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.11"; # Did you read the comment?

}
