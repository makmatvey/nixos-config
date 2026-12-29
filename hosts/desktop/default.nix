{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ./performance.nix
    ../../modules/system/base.nix
    ../../modules/hardware/desktop.nix
    ../../modules/desktop/hyprland.nix
    ../../modules/desktop/splash.nix
    ../../modules/development/containers.nix
  ];

  networking.hostName = "desktop";
  services.windscribe.enable = true;
  system.stateVersion = "26.11";
}
