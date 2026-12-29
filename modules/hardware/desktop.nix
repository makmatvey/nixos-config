{ config, pkgs, ... }:
let
  # This USB/SATA bridge reports the AS350 as a rotating disk to the kernel.
  # Match the ATA identity before mounting Btrfs. The writeback controller
  # has already picked the HDD target (75000 us) by the time udev runs.
  # Reset that target to the kernel default after correcting rotational.
  apacerMatch = ''ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_MODEL}=="Apacer_AS350_512GB", ENV{ID_ATA_ROTATION_RATE_RPM}=="0"'';
  apacerRule = ''
    ${apacerMatch}, ATTR{queue/rotational}="0"
    ${apacerMatch}, ATTR{queue/wbt_lat_usec}=="75000", ATTR{queue/wbt_lat_usec}="-1"
  '';
in {
  boot.initrd.services.udev.rules = apacerRule;
  services.udev.extraRules = apacerRule;

  # Prefer responsiveness while leaving frequency selection and thermal limits to AMD P-State.
  boot.kernel.sysfs.devices.system.cpu.cpufreq."policy[0-9]*".energy_performance_preference = "performance";

  # TP-Link 2357:013f uses rtw89_8852au, available from Linux 7.4.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.initrd.availableKernelModules = [
    "xhci_pci" "usb_storage" "uas" "sd_mod" "usbhid"
  ];
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = true;

  nixpkgs.config.allowUnfree = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics.enable = true;
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  fileSystems."/".options = [ "compress=zstd:3" "noatime" ];
  fileSystems."/home".options = [ "compress=zstd:3" "noatime" ];
  fileSystems."/nix".options = [ "compress=zstd:3" "noatime" ];
  zramSwap.enable = true;
}
