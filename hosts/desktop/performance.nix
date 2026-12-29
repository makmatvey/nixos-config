{ config, lib, ... }:
let
  MiB = 1024 * 1024;
  zramOnly =
    config.zramSwap.enable && config.zramSwap.writebackDevice == null && config.swapDevices == [ ];
in
{
  boot.kernel.sysctl = {
    # The AS350 shares its xHCI controller with Wi-Fi. Start writeback
    # early and throttle writers at roughly one second of sequential I/O.
    "vm.dirty_background_bytes" = 64 * MiB;
    "vm.dirty_bytes" = 256 * MiB;

    # Cold anonymous pages can go to zram before evicting more file cache.
    # Avoid decompressing adjacent swap pages on a random fault.
    "vm.swappiness" = lib.mkIf zramOnly 120;
    "vm.page-cluster" = lib.mkIf zramOnly 0;
  };

  # NetworkManager still honours explicit power settings in each profile.
  networking.networkmanager.wifi.powersave = false;

  # Ryzen 5 5500, 6 cores / 12 threads, 16 GiB. Keep parallel downloads
  # independent of the number of simultaneous local builds.
  nix.settings = {
    max-jobs = 2;
    cores = 6;
  };

  # Compete directly with user.slice (weight 100) only under contention.
  # An idle desktop leaves all CPUs available to the builders.
  systemd.slices.nixbuild = {
    description = "Nix daemon and local builds";
    sliceConfig.CPUWeight = 50;
  };
  systemd.services.nix-daemon.serviceConfig.Slice = "nixbuild.slice";

  # NixOS runs the optimiser with idle CPU and I/O scheduling.
  nix.optimise = {
    automatic = true;
    dates = [ "monthly" ];
  };
}
