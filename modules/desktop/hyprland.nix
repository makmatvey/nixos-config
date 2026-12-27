{ pkgs, lib, ... }:
let
  enabled = id: !(builtins.elem id (builtins.fromJSON (builtins.readFile ../removed.json)));
in
{
  imports = [ ./login.nix ];

  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;
  security.pam.services.hyprlock = { };
  programs.thunar.enable = enabled "thunar";
  programs.dconf.enable = true;
  services.gvfs.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  environment.systemPackages = with pkgs; [
    kitty fuzzel waybar
    playerctl wl-clipboard grim slurp
    hyprpaper hyprlock hypridle libnotify
  ] ++ lib.optional (enabled "org.pulseaudio.pavucontrol") pavucontrol;
  fonts.packages = with pkgs; [ corefonts nerd-fonts.jetbrains-mono noto-fonts noto-fonts-color-emoji ];
}
