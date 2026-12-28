{ pkgs, lib, ... }:
let
  enabled = id: !(builtins.elem id (builtins.fromJSON (builtins.readFile ./removed.json)));
  dock = import ./dock.nix { inherit pkgs; };
  launcher = pkgs.writeShellScriptBin "graphite-apps" ''
    if systemctl --user start graphite-launcher.service &&
       systemctl --user kill --kill-whom=main --signal=SIGUSR1 graphite-launcher.service; then
      exit 0
    fi
    exec ${dock}/bin/graphite-dock --apps
  '';
in
{
  home.packages = [
    launcher
    dock
    pkgs.rofi
  ] ++ lib.optional (enabled "graphite-fastfetch") pkgs.fastfetch;
  # Started after the compositor imports the current session environment.
  systemd.user.services.graphite-launcher = {
    Unit.Description = "Application search for Hyprland";
    Service = {
      Type = "notify";
      ExecStart = "${dock}/bin/graphite-dock --apps-server";
      TimeoutStartSec = 5;
      Slice = "app.slice";
    };
  };
  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 26;
    gtk.enable = true;
    x11.enable = true;
  };
  xdg.configFile."hypr/snowflake.png".source =
    "${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png";
  xdg.configFile."fastfetch/config.jsonc".source = ./fastfetch.jsonc;
  xdg.desktopEntries = {
    graphite-codex = lib.mkIf (enabled "graphite-codex") {
      name = "Codex";
      exec = "kitty --class codex --hold -e codex";
      icon = "devassistant";
      categories = [ "Development" ];
    };
    graphite-youtube = lib.mkIf (enabled "graphite-youtube" && enabled "firefox") {
      name = "YouTube";
      exec = "firefox --new-window https://www.youtube.com/";
      icon = "youtube";
      categories = [ "AudioVideo" ];
    };
    graphite-fastfetch = lib.mkIf (enabled "graphite-fastfetch") {
      name = "Fastfetch";
      exec = "kitty --class fastfetch --hold -e fastfetch";
      icon = "distributor-logo-nixos";
      categories = [ "System" ];
    };
  };
}
