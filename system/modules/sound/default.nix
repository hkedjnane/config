{ config, pkgs, lib, ... }:
let
  # The kernel's audio-mute trigger only follows the internal sound card, so
  # drive the mute LED from the default sink (earbuds, HDMI...) instead.
  muteLed = "/sys/class/leds/platform::mute/brightness";
  syncMuteLed = pkgs.writeShellScript "sync-mute-led" ''
    pactl=${pkgs.pulseaudio}/bin/pactl
    sync() {
      case "$($pactl get-sink-mute @DEFAULT_SINK@)" in
        *yes) echo 1 > ${muteLed} ;;
        *) echo 0 > ${muteLed} ;;
      esac
    }
    sync
    # Sink events cover mute toggles, server events a change of default sink.
    $pactl subscribe | while read -r event; do
      case "$event" in
        *"on sink #"* | *"on server"*) sync ;;
      esac
    done
  '';
in
lib.mkIf (!config.remote) {

  # Enable sound with pipewire.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;

    # Make a Bluetooth headset the default output as soon as it connects.
    # When it disconnects, WirePlumber falls back to the previous default.
    wireplumber.extraScripts."custom/bluetooth-autoswitch.lua" = ''
      log = Log.open_topic ("s-custom-bt-autoswitch")

      SimpleEventHook {
        name = "custom/bluetooth-autoswitch",
        interests = {
          EventInterest {
            Constraint { "event.type", "=", "node-added" },
            Constraint { "media.class", "=", "Audio/Sink" },
            Constraint { "node.name", "matches", "bluez_output.*" },
          },
        },
        execute = function (event)
          local node = event:get_subject ()
          local name = node.properties ["node.name"]

          local om = event:get_source ():call ("get-object-manager", "metadata")
          local metadata = om:lookup { Constraint { "metadata.name", "=", "default" } }
          if metadata == nil then
            return
          end

          log:info ("bluetooth sink added, making it the default: " .. name)
          metadata:set (0, "default.configured.audio.sink", "Spa:String:JSON",
              Json.Object { ["name"] = name }:to_string ())
        end
      }:register ()
    '';

    wireplumber.extraConfig."99-bluetooth-autoswitch" = {
      "wireplumber.components" = [{
        name = "custom/bluetooth-autoswitch.lua";
        type = "script/lua";
        provides = "custom.bluetooth-autoswitch";
      }];
      "wireplumber.profiles".main."custom.bluetooth-autoswitch" = "required";
    };
  };

  # Detach the LED from the kernel trigger and let the audio group write it.
  services.udev.extraRules = lib.mkIf config.thinkpad ''
    ACTION=="add", SUBSYSTEM=="leds", KERNEL=="platform::mute", ATTR{trigger}="none", RUN+="${pkgs.coreutils}/bin/chgrp audio /sys%p/brightness", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys%p/brightness"
  '';

  systemd.user.services.mute-led = lib.mkIf config.thinkpad {
    description = "Sync the mute LED with the default audio output";
    wantedBy = [ "default.target" ];
    after = [ "pipewire-pulse.service" ];
    serviceConfig = {
      ExecStart = syncMuteLed;
      Restart = "always";
      RestartSec = 2;
    };
  };
}
