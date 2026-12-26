{ pkgs, ... }:
{
  services.xserver = {
    enable = true;
    displayManager.lightdm.enable = true;
    windowManager.i3.enable = true;
    xkb = {
      layout = "us,ru";
      options = "grp:alt_shift_toggle";
    };
  };
  services.displayManager.defaultSession = "none+i3";
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;
  programs.nm-applet.enable = true;
  programs.thunar.enable = true;
  environment.systemPackages = with pkgs; [
    kitty dmenu i3status i3lock xterm pavucontrol
  ];
}
