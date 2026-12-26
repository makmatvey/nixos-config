{ pkgs, ... }:
{
  xdg.configFile = {
    "hypr/hyprland.lua".source = ./hyprland.lua;
    "waybar/config".source = ./waybar.json;
    "waybar/style.css".source = ./waybar.css;
    "kitty/kitty.conf".source = ./kitty.conf;
    "fuzzel/fuzzel.ini".source = ./fuzzel.ini;
    "hypr/hyprlock.conf".source = ./hyprlock.conf;
  };
  home.file.".local/bin/desktop-panel" = {
    source = ./desktop-panel;
    executable = true;
  };
  home.sessionPath = [ "$HOME/.local/bin" ];
  home.packages = with pkgs; [ hyprlock swaynotificationcenter pavucontrol ];
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
    };
  };
}
