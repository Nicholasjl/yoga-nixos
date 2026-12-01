{ config, lib, ... }:
{
  imports = [ ./hardware-configuration.nix ./lid-guard.nix ];
  boot.loader.systemd-boot.enable = true;
  boot.loader.timeout = 2;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelParams = [ "mem_sleep_default=s2idle" ];
  networking.hostName = lib.mkDefault "yoga";
  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  users.users.${config.yoga.user} = {
    isNormalUser = true;
    uid = config.yoga.uid;
    extraGroups = [ "wheel" "networkmanager" "video" ];
  };
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  system.stateVersion = "26.05";
}
