{ pkgs, lib, ... }:
{
  options = with lib; with types; {
    darkmode = mkOption { type = bool; default = true; };
    remote = mkOption { type = bool; default = false; };
    thinkpad = mkOption { type = bool; default = false; };
    manageBoot = mkOption { type = bool; default = true; };
    managePower = mkOption { type = bool; default = true; };
    hostname = mkOption { type = str; default = "nixos"; };
    userList = mkOption { type = attrs; default = {}; };
    sync = mkOption { type = bool; default = false; };
    gaming = mkOption { type = bool; default = false; };
    apollo = mkOption { type = bool; default = false; };
    ssh = mkOption { type = bool; default = false; };
    swapfile_gb = mkOption { type = int; default = 16; };
    isStockly = mkOption { type = bool; default = false; };
    git = mkOption { type = attrs; default = {}; };
    tailscale = mkOption { type = bool; default = false;};
    userName = mkOption { type = str; default = "user"; };
    homeDirectory = mkOption { type = str; default = "/home/user"; };
    allowedTCPPorts = mkOption { type = listOf int; default = []; };
  };
}
