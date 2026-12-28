{ config, pkgs, lib, ... }:
let
  isDesktop = config.hostname == "desktop";
in
lib.mkIf (!config.remote && config.gaming) {
  programs.steam = {
    enable = true;
    # HDR for every Proton game (native Wayland driver is required for it)
    package = pkgs.steam.override {
      extraEnv = {
        PROTON_ENABLE_WAYLAND = "1";
        PROTON_ENABLE_HDR = "1";
        # Upgrade FSR 3.1 to FSR4: GE-Proton reads the first, Valve's Proton the second
        PROTON_FSR4_UPGRADE = "1";
        FSR4_UPGRADE = "1";
      } // lib.optionalAttrs isDesktop {
        # Steam's desktop entry asks for the non-default GPU (DRI_PRIME=1). Here
        # that is the iGPU for Vulkan, which corrupts Steam Link VR, so pin
        # Vulkan and OpenGL to the RX 9070 XT.
        DRI_PRIME = "pci-0000_03_00_0";
      };
    };
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };
  programs.gamemode.enable = true;

  # NTSYNC: the kernel's native implementation of Windows sync objects. Proton
  # uses it when /dev/ntsync exists, else falls back to fsync. The driver is
  # built as a module and nothing loads it on its own; it is made for
  # unprivileged use, so let every user open it.
  boot.kernelModules = lib.mkIf isDesktop [ "ntsync" ];
  services.udev.extraRules = lib.mkIf isDesktop ''
    KERNEL=="ntsync", MODE="0666"
  '';

  # Always on mains power, so keep the CPU in performance mode for steadier
  # frame times. With amd-pstate-epp this also sets the EPP to performance.
  powerManagement.cpuFreqGovernor = lib.mkIf isDesktop "performance";

  # The Wi-Fi card (RTL8852CE) serves as a hotspot for the Quest. Its power
  # saving stalls the link for 100 ms at a time, so turn it all off.
  boot.extraModprobeConfig = lib.mkIf isDesktop ''
    options rtw89_core disable_ps_mode=y
    options rtw89_pci disable_aspm_l1=y disable_aspm_l1ss=y disable_clkreq=y
  '';

  # SteamVR's compositor needs a high-priority GPU queue for async
  # reprojection. amdgpu only grants one with CAP_SYS_NICE, which Steam's
  # bubblewrap sandbox drops, so use an amdgpu module with that check removed.
  boot.extraModulePackages = lib.mkIf isDesktop [
    (pkgs.callPackage ./amdgpu-high-priority.nix {
      kernel = config.boot.kernelPackages.kernel;
    })
  ];

  # On Windows AMD's driver switches to its VR power profile for VR apps;
  # amdgpu never does. Hold the RX 9070 XT in that profile while SteamVR's
  # compositor runs, and put the default back when it exits.
  systemd.services.vr-gpu-profile = lib.mkIf isDesktop (
    let
      dev = "/sys/bus/pci/devices/0000:03:00.0";
      restore = ''
        echo 0 > ${dev}/pp_power_profile_mode
        echo auto > ${dev}/power_dpm_force_performance_level
      '';
    in
    {
      description = "amdgpu VR power profile while SteamVR runs";
      wantedBy = [ "multi-user.target" ];
      path = [ pkgs.procps ];
      script = ''
        active=0
        while sleep 3; do
          if pgrep -x vrcompositor > /dev/null; then
            if [ "$active" = 0 ]; then
              # Some kernels only accept a profile in manual mode.
              if ! echo 4 > ${dev}/pp_power_profile_mode 2> /dev/null; then
                echo manual > ${dev}/power_dpm_force_performance_level
                echo 4 > ${dev}/pp_power_profile_mode
              fi
              active=1
              echo "SteamVR running: VR power profile on"
            fi
          elif [ "$active" = 1 ]; then
            ${restore}
            active=0
            echo "SteamVR stopped: default power profile restored"
          fi
        done
      '';
      postStop = restore;
      serviceConfig = {
        Restart = "always";
        RestartSec = 10;
      };
    }
  );
}
