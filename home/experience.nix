{ pkgs, lib, ... }:
let
  enabled = id: !(builtins.elem id (builtins.fromJSON (builtins.readFile ./removed.json)));
  dock = import ./dock.nix { inherit pkgs; };
  # Warm only the immutable binaries measured on this USB-attached SSD.
  startupFiles = lib.optionals (enabled "firefox") [
    "${pkgs.firefox}/lib/firefox/libxul.so"
    "${pkgs.firefox}/lib/firefox/omni.ja"
    "${pkgs.firefox}/lib/firefox/browser/omni.ja"
  ] ++ lib.optional (enabled "org.telegram.desktop")
    "${pkgs.telegram-desktop}/bin/.Telegram-wrapped";
  warmCache = pkgs.writeText "warm-app-cache.py" ''
    import os
    import sys

    def memory_available():
        with open("/proc/meminfo") as mem:
            return any(line.startswith("MemAvailable:") and int(line.split()[1]) >= 4 * 1024**2
                       for line in mem)

    step = 256 * 1024
    budget = 768 * 1024**2
    requested = 0
    for path in sys.argv[1:]:
        try:
            with open(path, "rb") as f:
                end = min(os.fstat(f.fileno()).st_size, budget - requested)
                for offset in range(0, end, step):
                    if offset % (16 * 1024**2) == 0 and not memory_available():
                        sys.exit(0)
                    size = min(step, end - offset)
                    os.posix_fadvise(f.fileno(), offset, size, os.POSIX_FADV_WILLNEED)
                    requested += size
        except OSError as error:
            print(error, file=sys.stderr)
    print(f"Requested {requested // 1024**2} MiB of reclaimable file cache")
  '';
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
  systemd.user.services.graphite-warm-cache = {
    Unit.Description = "Warm frequently used application files after login";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 -I ${warmCache} ${lib.concatStringsSep " " startupFiles}";
      Nice = 19;
      IOSchedulingClass = "idle";
      Slice = "background.slice";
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
