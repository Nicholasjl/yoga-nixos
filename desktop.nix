{ config, lib, pkgs, ... }:
let
  lockedNiriSession = pkgs.writeShellScript "locked-niri-session" ''
    systemctl='${pkgs.systemd}/bin/systemctl'
    lock_ipc() {
      ${pkgs.coreutils}/bin/timeout 1s ${pkgs.systemd}/bin/systemd-run \
        --user --quiet --wait --pipe ${pkgs.noctalia-shell}/bin/noctalia-shell ipc call lockScreen "$@"
    }

    (
      while (( SECONDS < 15 )); do
        if lock_ipc prepareSleep >/dev/null 2>/dev/null \
          && [ "$(lock_ipc sleepReady 2>/dev/null)" = true ] \
          && lock_ipc finishSleep >/dev/null 2>/dev/null; then
          "$systemctl" --user unset-environment NOCTALIA_STARTUP_LOCK
          exit 0
        fi
        ${pkgs.coreutils}/bin/sleep 0.1
      done
      echo "Noctalia did not confirm a secure startup lock; stopping Niri" >&2
      "$systemctl" --user stop niri.service
    ) &
    lock_watchdog=$!
    trap 'kill "$lock_watchdog" 2>/dev/null || true' EXIT
    NOCTALIA_STARTUP_LOCK=1 ${pkgs.niri}/bin/niri-session
    session_status=$?
    "$systemctl" --user unset-environment NOCTALIA_STARTUP_LOCK
    exit "$session_status"
  '';
in
{
  imports = [ ./touch.nix ./shell.nix ./dock-icons.nix ];
  nixpkgs.overlays = [ (final: prev: { niri = prev.niri.overrideAttrs (old: { patches = (old.patches or []) ++ [ ./niri-touch-pan.patch ]; }); }) ];
  programs.steam.enable = true;
  programs.niri.enable = true;
  programs.niri.useNautilus = false;
  services.greetd.enable = true;
  systemd.services.greetd.wants = lib.optional config.yoga.fingerprint.enable "fprintd.service";
  services.greetd.settings.initial_session = lib.mkIf config.yoga.startupLock.enable {
    user = config.yoga.user;
    command = lockedNiriSession;
  };
  services.greetd.settings.default_session.command =
    "${pkgs.noctalia-greeter}/bin/noctalia-greeter-session -- --session niri";
  services.accounts-daemon.enable = true;
  systemd.tmpfiles.rules = [ "d /var/lib/noctalia-greeter 0750 greeter greeter -" ];
  hardware.graphics.enable = true;
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];
  hardware.sensor.iio.enable = true;
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="platform", KERNEL=="VPC2004:00", TEST=="conservation_mode", ATTR{conservation_mode}="1"
  '';
  services.udev.packages = [ pkgs.brightnessctl (pkgs.writeTextFile {
    name = "yoga-tablet-switch-access";
    destination = "/lib/udev/rules.d/70-yoga-switch.rules";
    text = ''
    SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Lenovo Yoga Tablet Mode Control switch", TAG+="uaccess"
    '';
  }) ];
  services.pipewire = { enable = true; alsa.enable = true; pulse.enable = true; };
  security.rtkit.enable = true;
  services.upower.enable = true;
  services.auto-cpufreq = {
    enable = true;
    settings.charger = { governor = "powersave"; turbo = "never"; energy_performance_preference = "balance_power"; platform_profile = "balanced"; };
    settings.battery = { governor = "powersave"; turbo = "never"; energy_performance_preference = "power"; platform_profile = "low-power"; };
  };
  zramSwap.enable = true;
  nixpkgs.config.allowUnfree = true;
  fonts.packages = [ pkgs.noto-fonts-cjk-sans ];
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [ (fcitx5-rime.override { rimeDataPkgs = [ rime-ice ]; }) fcitx5-gtk (import ./softkeys/addon.nix { inherit pkgs; }) ];
    fcitx5.waylandFrontend = true;
  };
  environment.systemPackages = with pkgs; [
    (import ./codex-cli.nix { inherit pkgs; })
    (google-chrome.override { commandLineArgs = "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3"; })
    kitty brave waybar fuzzel brightnessctl wireplumber powertop iio-niri
  ];
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
