{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/system/base.nix
    ../../modules/hardware/desktop.nix
    ../../modules/desktop/hyprland.nix
  ];

  networking.hostName = "desktop";
  system.stateVersion = "26.11";
}
