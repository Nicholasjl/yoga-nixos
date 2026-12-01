{ lib, ... }:
{
  options.yoga = {
    user = lib.mkOption {
      type = lib.types.str;
      default = "yoga";
      description = "Local desktop account name.";
    };
    uid = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1000;
      description = "Numeric UID of the desktop account.";
    };
    fingerprint.enable = lib.mkEnableOption "Synaptics Tudor fingerprint support";
    lidGuard.enable = lib.mkEnableOption "debounced lid suspend on a Lenovo Yoga with a tablet-mode switch";
    startupLock.enable = lib.mkEnableOption "automatic graphical startup into the Noctalia lock screen";
    hapi.enable = lib.mkEnableOption "HAPI runner and hourly Codex model catalog refresh";
  };
}
