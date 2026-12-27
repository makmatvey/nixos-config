{ pkgs, ... }:
let
  # Match the desktop mode, keyboard and flat pointer speed before sign-in.
  greeterConfig = (pkgs.formats.ini { }).generate "weston-greeter.ini" {
    core.idle-time = 0;
    output = {
      name = "DP-1";
      mode = "1920x1080@180";
    };
    keyboard = {
      keymap_layout = "us,ru";
      keymap_model = "pc104";
      keymap_options = "grp:alt_shift_toggle";
    };
    libinput = {
      enable-tap = true;
      left-handed = false;
      accel-profile = "flat";
      accel-speed = "-0.125";
    };
    shell = {
      startup-animation = "none";
      close-animation = "none";
      background-color = "0x040b16";
    };
  };
  theme = pkgs.runCommand "graphite-sddm" { } ''
    dir=$out/share/sddm/themes/graphite
    mkdir -p "$dir"
    cp ${./login.qml} "$dir/Main.qml"
    ln -s ${import ../../home/wallpaper.nix { inherit pkgs; }} "$dir/background.png"
    ln -s ${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png "$dir/snowflake.png"
    cat > "$dir/metadata.desktop" <<EOF
    [SddmGreeterTheme]
    Name=Graphite
    Type=sddm-theme
    Version=1.0
    MainScript=Main.qml
    Theme-Id=graphite
    Theme-API=2.0
    QtVersion=6
    EOF
  '';
in
{
  services.displayManager = {
    defaultSession = "hyprland";
    sddm = {
      enable = true;
      wayland.enable = true;
      wayland.compositorCommand = "${pkgs.weston}/bin/weston --shell=kiosk -c ${greeterConfig}";
      theme = "graphite";
      settings.Theme = {
        CursorTheme = "Bibata-Modern-Ice";
        CursorSize = 26;
      };
    };
  };
  services.xserver.xkb = {
    layout = "us,ru";
    options = "grp:alt_shift_toggle";
  };
  environment.systemPackages = [ theme pkgs.bibata-cursors ];
}
