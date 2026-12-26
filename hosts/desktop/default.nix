{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/system/base.nix
    ../../modules/hardware/desktop.nix
    ../../modules/desktop/i3.nix
  ];

  networking.hostName = "desktop";
  system.stateVersion = "26.11";
}
