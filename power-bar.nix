{ pkgs, ... }:
{
  systemd.services.yoga-power = {
    description = "Read Yoga battery and CPU power for the desktop bar";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.python3}/bin/python3 ${./power-status.py}";
      RuntimeDirectory = "yoga-power";
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      NoNewPrivileges = true;
      CapabilityBoundingSet = "";
      Restart = "on-failure";
      RestartSec = 4;
    };
  };
}
