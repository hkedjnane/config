{ config, lib, pkgs, ... }:
lib.mkIf (!config.remote) {
  # Secret Service provider (org.freedesktop.secrets) for apps that store
  # credentials in the desktop keyring, e.g. Proton Mail Bridge.
  #
  # This is services.gnome.gnome-keyring spelled out, minus gcr_3: gcr provides
  # the GUI password prompter, which we don't want. Without it a locked keyring
  # makes requests fail instead of popping a window; unlock it from a terminal
  # (`keyring-unlock`) or via PAM below.
  environment.systemPackages = [ pkgs.gnome-keyring ];
  services.dbus.packages = [ pkgs.gnome-keyring ];
  xdg.portal.extraPortals = [ pkgs.gnome-keyring ];
  security.wrappers.gnome-keyring-daemon = {
    owner = "root";
    group = "root";
    capabilities = "cap_ipc_lock=ep";
    source = "${pkgs.gnome-keyring}/bin/gnome-keyring-daemon";
  };

  # Keep using the ssh-agent user service from home-manager instead of
  # gnome-keyring's gcr-ssh-agent, which would take over SSH_AUTH_SOCK.
  services.gnome.gcr-ssh-agent.enable = false;

  # Unlock the login keyring with the account password: on password logins
  # (tuigreet goes through the `login` stack) and, since autologin starts
  # Hyprland locked without a password, on the first hyprlock unlock.
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.hyprlock.enableGnomeKeyring = true;
}
