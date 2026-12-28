{ pkgs, lib, config, ... }:
let
  # Pinned in rollercoaster.lock.json; bump by changing its rev
  lock = lib.importJSON ./rollercoaster.lock.json;
  src = builtins.fetchGit { inherit (lock) url ref rev; };
  rollercoaster = pkgs.callPackage ./package.nix { inherit src; inherit (lock) rev; };
in {
  # Desktops only: on remote machines the app installs `rc` itself.
  home.packages = lib.mkIf (!config.remote) [ rollercoaster ];
}
