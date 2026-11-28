{ config, pkgs, lib, ... }:
let
  hapi = pkgs.stdenvNoCC.mkDerivation {
    pname = "hapi";
    version = "0.35.1";
    src = pkgs.fetchurl {
      url = "https://registry.npmjs.org/@twsxtd/hapi-linux-x64/-/hapi-linux-x64-0.35.1.tgz";
      hash = "sha512-m/xN0HUiuHb2CbwuiIXD/YzA+Doug7qt1w9gzWKI4lH1PHvp9zg7O5Eetp9v/p4j12mDToOtGwi+AeSlDBjoHg==";
    };
    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      install -Dm755 bin/hapi "$out/bin/hapi"
    '';
  };
in {
  config = lib.mkIf config.yoga.hapi.enable {
    programs.nix-ld.enable = true;
    environment.systemPackages = [ hapi pkgs.bubblewrap ];
    systemd.user.services.codex-model-sync = {
      description = "Refresh the OpenAI Codex model catalog";
      unitConfig.ConditionUser = config.yoga.user;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.python3}/bin/python3 ${./sync-codex-models.py}";
      };
    };
    systemd.user.timers.codex-model-sync = {
      wantedBy = [ "timers.target" ];
      unitConfig.ConditionUser = config.yoga.user;
      timerConfig = {
        OnCalendar = "hourly";
        Persistent = true;
      };
    };
    systemd.user.services.hapi-runner = {
      description = "HAPI runner for Yoga";
      wantedBy = [ "default.target" ];
      unitConfig.ConditionUser = config.yoga.user;
      environment.PATH = lib.mkForce "/etc/profiles/per-user/${config.yoga.user}/bin:/run/current-system/sw/bin";
      environment.HAPI_CODEX_MODEL_CATALOG_JSON = "${config.users.users.${config.yoga.user}.home}/.codex/model-catalogs/openai.json";
      serviceConfig = {
        WorkingDirectory = "${config.users.users.${config.yoga.user}.home}";
        ExecStart = "${hapi}/bin/hapi runner start-sync --workspace-root ${config.users.users.${config.yoga.user}.home}";
        Restart = "always";
        RestartSec = 5;
      };
    };
  };
}
