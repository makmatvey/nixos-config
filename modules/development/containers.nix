{ ... }:
{
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  # The greeter has no subordinate IDs. Append to NixOS's !root condition.
  systemd.user.services.docker.unitConfig.ConditionUser = [ "!sddm" ];
}
