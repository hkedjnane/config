{ config, pkgs, lib, ... }:
let
  # ~/.ssh/main_identity.pub, the only key sshd accepts
  mainIdentity = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBSCvKuX9qoaE4lWds2gBRf0a1ZqsYbMNFY4JbAkWS1R main_identity";
in
lib.mkIf (config.remote || config.ssh) {
  assertions = [{
    assertion = config.tailscale;
    message = "sshd is only reachable over tailscale, so enable tailscale on this machine";
  }];

  services.openssh = {
    enable = true;
    ports = [ 22 ];
    # Closed on every interface but tailscale, opened below
    openFirewall = false;
    # Only trust the keys set here, not ~/.ssh/authorized_keys
    authorizedKeysInHomedir = false;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AllowUsers = builtins.attrNames config.userList;
    };
  };

  networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [ 22 ];

  # Every user of the machine logs in with main_identity
  users.users = lib.mapAttrs (_: _: { openssh.authorizedKeys.keys = [ mainIdentity ]; }) config.userList;
}
