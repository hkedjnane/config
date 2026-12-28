{ pkgs, lib, config, ... }:
let
  # Opening a menu closes any wofi already open, so menus never stack
  wofi = pkgs.writeShellApplication {
    name = "wofi";
    runtimeInputs = [ pkgs.procps ];
    text = ''
      if pkill -x .wofi-wrapped; then
        for _ in $(seq 50); do
          pgrep -x .wofi-wrapped >/dev/null || break
          sleep 0.01
        done
      fi
      exec ${pkgs.wofi}/bin/wofi "$@"
    '';
  };
in
lib.mkIf (!config.remote) {
  programs.wofi = {
    enable = true;
    package = wofi;
    style = builtins.readFile ./style.css;
    settings = {
      show = "drun";
      width = 750;
      height = 400;
      always_parse_args = "true";
      show_all = "false";
      term = "kitty";
      hide_scroll = "true";
      print_command = "true";
      insensitive = "true";
      prompt = "";
      columns = 2;
    };
  };

}
