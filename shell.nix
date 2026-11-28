{ config, pkgs, lib, ... }:
let
  settings = pkgs.writeText "noctalia-yoga-settings.json" (builtins.toJSON {
    settingsVersion = 59;
    general = { autoStartAuth = true; allowPasswordWithFprintd = true; language = "zh-CN"; showChangelogOnStartup = false; };
    brightness.backlightDeviceMappings = [ { output = "eDP-1"; device = "/sys/class/backlight/intel_backlight"; } ];
    controlCenter.cards = map (id: { inherit id; enabled = true; }) [
      "profile-card" "shortcuts-card" "brightness-card" "audio-card" "weather-card" "media-sysmon-card"
    ];
    bar = {
      position = "top"; showCapsule = false; outerCorners = false;
      backgroundOpacity = 0.96; contentPadding = 6; widgetSpacing = 4; fontScale = 1.1;
      marginVertical = 0; marginHorizontal = 0;
      widgets = {
        left = [
          { id = "Launcher"; icon = "apps"; colorizeSystemIcon = "primary"; }
          { id = "Workspace"; pillSize = 0.8; focusedColor = "primary"; }
        ];
        center = [
          { id = "Clock"; formatHorizontal = "HH:mm"; clockColor = "primary"; }
          { id = "Clock"; formatHorizontal = "M月d日 ddd"; clockColor = "none"; }
        ];
        right = [
          { id = "Tray"; }
          { id = "NotificationHistory"; hideWhenZeroUnread = true; }
          { id = "CustomButton"; icon = "bolt"; colorizeSystemIcon = "tertiary";
            textCommand = "cat /run/yoga-power/status.json"; parseJson = true;
            textIntervalMs = 4000; maxTextLength = { horizontal = 40; vertical = 0; };
            showExecTooltip = false;
          }
          { id = "Battery"; displayMode = "icon-always"; }
          { id = "ControlCenter"; icon = "adjustments-horizontal"; colorizeSystemIcon = "primary"; }
        ];
      };
    };
    dock = {
      enabled = true; position = "right"; displayMode = "exclusive"; dockType = "floating"; floatingRatio = 0; size = 1.6;
      showLauncherIcon = true; launcherPosition = "start"; groupApps = true;
      pinnedApps = [ "yoga-maximize" "brave-browser" "org.gnome.Nautilus" "com.mitchellh.ghostty" "yoga-keyboard" "yoga-ime" ];
    };
    appLauncher = { viewMode = "grid"; iconMode = "system"; terminalCommand = "ghostty -e"; };
    wallpaper.directory = "${pkgs.nixos-artwork.wallpapers.moonscape}/share/backgrounds/nixos";
  });
  entry = name: icon: exec: {
    inherit name icon exec;
    terminal = false;
    categories = [ "Utility" ];
  };
in {
  imports = [ ./power-bar.nix ./yoga-sleep.nix ];
  nixpkgs.overlays = [ (final: prev: {
    noctalia-shell = prev.noctalia-shell.overrideAttrs (old: {
      patches = (old.patches or []) ++ [ ./noctalia-dock.patch ./noctalia-sleep.patch ./noctalia-startup-lock.patch ];
      postInstall = (old.postInstall or "") + ''
        ${prev.qt6.qtshadertools}/bin/qsb --qt6 -o "$out/share/noctalia-shell/Modules/Dock/dock-corner.frag.qsb" ${./dock-corner.frag}
      '';
    });
    brave = (prev.brave.override {
      commandLineArgs = "--ozone-platform=wayland --enable-wayland-ime --wayland-text-input-version=3";
    }).overrideAttrs (old: {
      postFixup = (old.postFixup or "") + ''
        mkdir -p "$out/share/icons/hicolor/scalable/apps"
        ln -sf "${prev.papirus-icon-theme}/share/icons/Papirus/48x48/apps/brave-browser.svg" "$out/share/icons/hicolor/scalable/apps/brave-browser.svg"
      '';
    });
  }) ];
  systemd.user.services.noctalia = {
    description = "Noctalia desktop shell";
    after = [ "niri.service" ];
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    environment.LANG = "zh_CN.UTF-8";
    environment.PATH = lib.mkForce "/etc/profiles/per-user/${config.yoga.user}/bin:/run/current-system/sw/bin";
    serviceConfig = {
      ExecStart = "${pkgs.noctalia-shell}/bin/noctalia-shell";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };
  services.accounts-daemon.enable = true;
  hardware.i2c.enable = true;
  services.power-profiles-daemon.enable = false;
  environment.systemPackages = [ pkgs.noctalia-shell pkgs.papirus-icon-theme pkgs.nautilus (import ./softkeys/toggle.nix { inherit pkgs; }) ];
  i18n.supportedLocales = [ "en_US.UTF-8/UTF-8" "zh_CN.UTF-8/UTF-8" ];
  home-manager.users.${config.yoga.user} = { lib, ... }: {
    home.activation.seedDesktopShell = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p "$HOME/.config/noctalia"
      if [ ! -e "$HOME/.config/noctalia/settings.json" ]; then
        install -m 600 ${settings} "$HOME/.config/noctalia/settings.json"
      fi
    '';
    xdg.configFile."fcitx5/conf/classicui.conf".text = ''
      Font=Noto Sans CJK SC 16
      MenuFont=Noto Sans CJK SC 14
      Vertical Candidate List=False
    '';
    xdg.desktopEntries = {
      codex-cli = entry "Codex CLI" "utilities-terminal" "ghostty -e codex";
      yoga-fullscreen = entry "全屏 / 退出全屏" "view-fullscreen" "niri msg action fullscreen-window";
      yoga-maximize = entry "最大化 / 还原窗口列" "${./icons/maximize.svg}" "niri msg action maximize-column";
      yoga-keyboard = entry "屏幕键盘" "${./icons/keyboard.svg}" "systemctl --user kill --kill-whom=main --signal=SIGRTMIN yoga-keyboard.service";
      yoga-ime = entry "中英文切换" "${./icons/language.svg}" "yoga-toggle-ime";
      yoga-ime-recover = entry "恢复中文输入" "view-refresh" "systemctl --user restart app-org.fcitx.Fcitx5@autostart.service";
    };
    xdg.configFile."systemd/user/app-org.fcitx.Fcitx5@autostart.service.d/recovery.conf".text = ''
      [Service]
      Restart=on-failure
      RestartSec=2s
    '';
  };
}
