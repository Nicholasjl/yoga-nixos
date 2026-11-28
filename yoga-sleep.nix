{ config, lib, pkgs, ... }:
let
  ipc = "${pkgs.systemd}/bin/systemd-run --user --quiet --wait --pipe ${pkgs.noctalia-shell}/bin/noctalia-shell ipc call lockScreen";
in {
  systemd.services.yoga-sleep-lock = {
    description = "Secure the Yoga desktop and release fingerprint authentication before sleep";
    requiredBy = [ "sleep.target" ];
    before = [ "sleep.target" "tudor-host-sleep.service" ];
    unitConfig = {
      StopWhenUnneeded = true;
      ConditionPathExistsGlob = "/run/user/${toString config.yoga.uid}/wayland-*";
    };
    environment.XDG_RUNTIME_DIR = "/run/user/${toString config.yoga.uid}";
    serviceConfig = {
      Type = "oneshot";
      User = config.yoga.user;
      RemainAfterExit = true;
      TimeoutStartSec = 12;
      # Start the reader concurrently with the lock screen's resume IPC.
      ExecStop = lib.mkIf config.yoga.fingerprint.enable "+${pkgs.systemd}/bin/systemctl --no-block start fprintd.service";
      ExecStopPost = "-${ipc} finishSleep";
    };
    script = ''
      set -eu
      ${ipc} prepareSleep
      for attempt in {1..40}; do
        if [ "$(${ipc} sleepReady)" = true ]; then exit 0; fi
        sleep 0.1
      done
      echo "Compositor did not confirm a secure lock before sleep" >&2
      exit 1
    '';
  };
}
