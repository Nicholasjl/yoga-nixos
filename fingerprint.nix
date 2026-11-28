{ config, lib, pkgs, options, ... }:
{
  # Enabling fprintd otherwise enables fingerprint auth on unrelated PAM services.
  options.security.pam.services = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ name, ... }: {
      config.fprintAuth = lib.mkOverride 900 (name == "noctalia");
    }));
  };
  config = lib.mkIf config.yoga.fingerprint.enable {
    services.synaptics-tudor-fingerprint.enable = true;
    # pthread_exit needs the unwinder loaded before the host enters its private root.
    services.synaptics-tudor-fingerprint.package =
      options.services.synaptics-tudor-fingerprint.package.default.overrideAttrs (old: {
        patches = (old.patches or []) ++ [ ./tudor-startup.patch ];
        postFixup = (old.postFixup or "") + ''
          ${pkgs.patchelf}/bin/patchelf --add-needed ${pkgs.stdenv.cc.cc.lib}/lib/libgcc_s.so.1 "$out/libexec/tudor/tudor_host"
        '';
      });
    services.udev.extraRules = ''
      ACTION=="add|bind", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="06cb", ATTR{idProduct}=="00be", ATTR{power/persist}="0", ATTR{power/control}="on"
    '';
    # Keep the driver backend available while fingerprint authentication stops.
    systemd.services.fprintd.after = [ "tudor-host-launcher.service" ];
    systemd.services.fprintd.serviceConfig.TimeoutStopSec = "8s";
    security.pam.services.noctalia.rules.auth.fprintd = {
      modulePath = lib.mkForce "${pkgs.fprintd}/lib/security/pam_fprintd.so";
      settings.timeout = -1;
    };
    systemd.user.services.noctalia.environment.NOCTALIA_PAM_SERVICE = "noctalia";
  };
}
