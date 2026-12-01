{ config, lib, pkgs, ... }:
let
  python = pkgs.python3.withPackages (ps: [ ps.evdev ]);
  systemd = "${pkgs.systemd}/bin";
in {
  systemd.services.yoga-lid-guard = lib.mkIf config.yoga.lidGuard.enable {
    description = "Suspend on sustained lid closure in laptop mode";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-logind.service" ];
    requires = [ "systemd-logind.service" ];
    serviceConfig = {
      ExecStart = "${systemd}/systemd-inhibit --what=handle-lid-switch --mode=block --who=Yoga-lid-guard --why=Confirm-lid-closure ${python}/bin/python3 ${./lid-guard.py} ${systemd}/systemctl ${systemd}/busctl";
      Restart = "always";
      RestartSec = "2s";
    };
  };
}
