{ config, pkgs, ... }:
let
  theme = pkgs.runCommand "plymouth-graphite" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    dir=$out/share/plymouth/themes/graphite
    mkdir -p "$dir"
    base=${config.boot.plymouth.package}/share/plymouth/themes/script
    cp "$base"/{box,bullet,entry,lock}.png "$dir/"
    cp ${import ../../home/wallpaper.nix { inherit pkgs; }} "$dir/background.png"
    cat > "$dir/graphite.plymouth" <<EOF
    [Plymouth Theme]
    Name=Graphite
    Description=Nocturne with an animated NixOS emblem
    ModuleName=script

    [script]
    ImageDir=$dir
    ScriptFile=$dir/graphite.script
    EOF

    rsvg-convert -o "$dir/medallion.png" <<'SVG'
    <svg xmlns="http://www.w3.org/2000/svg" width="320" height="320" viewBox="0 0 320 320">
      <defs>
        <radialGradient id="glow">
          <stop offset="0" stop-color="#62d5ff" stop-opacity=".4"/>
          <stop offset="1" stop-color="#62d5ff" stop-opacity="0"/>
        </radialGradient>
      </defs>
      <circle cx="160" cy="160" r="160" fill="url(#glow)"/>
      <circle cx="160" cy="160" r="100" fill="#071523" fill-opacity=".86" stroke="#6fa9cc" stroke-opacity=".45"/>
      <circle cx="160" cy="160" r="89" fill="none" stroke="#73baeb" stroke-opacity=".24" stroke-width="3"/>
    </svg>
    SVG
    rsvg-convert -o "$dir/orbit.png" <<'SVG'
    <svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 200 200">
      <defs>
        <linearGradient id="trail">
          <stop offset="0" stop-color="#69bfff" stop-opacity="0"/>
          <stop offset="1" stop-color="#b9eeff"/>
        </linearGradient>
      </defs>
      <path d="M11 100 A89 89 0 0 1 100 11" stroke="url(#trail)" stroke-linecap="round" stroke-width="4" fill="none"/>
      <circle cx="100" cy="11" r="4" fill="#d9f7ff"/>
    </svg>
    SVG
    cat ${./splash.script} > "$dir/graphite.script"
    # Use Plymouth's own password prompt and message display handlers.
    sed -n '/^fun dialog_setup/,/^Plymouth.SetDisplayPasswordFunction/p; /^message_sprite = Sprite/,$p' \
      "$base/script.script" >> "$dir/graphite.script"
  '';
in
{
  boot.plymouth = {
    enable = true;
    theme = "graphite";
    themePackages = [ theme ];
    logo = "${pkgs.nixos-icons}/share/icons/hicolor/128x128/apps/nix-snowflake.png";
  };
  # Have the final DRM device available before Plymouth picks a display.
  boot.initrd.kernelModules = [ "nvidia" "nvidia_modeset" "nvidia_uvm" "nvidia_drm" ];
  boot.initrd.systemd.services.plymouth-start.after = [ "systemd-modules-load.service" ];
  boot.plymouth.showDelay = 0;
  boot.consoleLogLevel = 1;
  boot.kernelParams = [
    "video=DP-1:1920x1080@180"
    "quiet" "systemd.show_status=false" "rd.systemd.show_status=false"
    "udev.log_level=3" "rd.udev.log_level=3" "vt.global_cursor_default=0"
    "logo.nologo" "plymouth.use-simpledrm=1"
  ];
}
