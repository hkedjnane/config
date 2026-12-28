{
  config = {
    darkmode = true;
    remote = false;
    thinkpad = true;
    manageBoot = true;
    managePower = true;
    sync = true;
    gaming = true;
    swapfile_gb = 16;
    hostname = "thinkpad";
    userList = {
      harsane = {
        isNormalUser = true;
        description = "Harrys Kedjnane";
        extraGroups = [ "networkmanager" "wheel" "audio" "video" "docker" ];
        packages = [ ];
        userConfig = import ./users/harsane.nix;
      };
      stockly = {
        isNormalUser = true;
        description = "Stockly Workstation";
        extraGroups = [ "networkmanager" "wheel" "audio" "video" "docker" ];
        packages = [ ];
        userConfig = import ./users/stockly.nix;
      };
    };
    tailscale = true;
    ssh = true;
  };
  imports = import ./imports.nix;
}
