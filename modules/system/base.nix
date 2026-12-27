{ pkgs, lib, ... }:
{
  boot.loader = {
    systemd-boot.enable = true;
    systemd-boot.configurationLimit = 8;
    efi.canTouchEfiVariables = false;
    timeout = 0;
  };

  time.timeZone = "Europe/Minsk";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.supportedLocales = [ "en_US.UTF-8/UTF-8" "ru_RU.UTF-8/UTF-8" ];
  console.keyMap = "us";
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  users.users.makmatvey = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "audio" ];
    openssh.authorizedKeys.keyFiles = [ ./laptop.pub ];
  };
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AllowUsers = [ "makmatvey" ];
    };
  };

  programs.git.enable = true;
  environment.systemPackages = with pkgs; [
    curl wget pciutils usbutils efibootmgr btrfs-progs
    socat tmux ripgrep jq
  ] ++ lib.optional (!(builtins.elem "nvim" (builtins.fromJSON (builtins.readFile ../removed.json)))) neovim;
}
