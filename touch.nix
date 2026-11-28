{ config, pkgs, ... }:
let
  service = description: command: {
    Unit = { Description = description; PartOf = [ "graphical-session.target" ]; };
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      ExecStart = command;
      Restart = "on-failure";
      RestartSec = 2;
      Environment = "PATH=/run/current-system/sw/bin";
    };
  };
  gestures = pkgs.writeShellScript "yoga-screen-gestures" ''
    exec ${pkgs.lisgd}/bin/lisgd -d /dev/input/yoga-touchscreen -t 60 -m 1150 -r 22 \
      -g '1,DU,B,*,R,niri msg action toggle-overview' \
      -g '3,DU,*,*,R,niri msg action focus-workspace-down' \
      -g '3,UD,*,*,R,niri msg action focus-workspace-up' \
      -g '4,UD,*,*,R,niri msg action fullscreen-window' \
      -g '4,DU,*,*,R,niri msg action fullscreen-window'
  '';
in {
  services.udev.packages = [ (pkgs.writeTextFile {
    name = "yoga-touchscreen-access";
    destination = "/lib/udev/rules.d/70-yoga-touchscreen.rules";
    text = ''SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="Wacom HID 51E3 Finger", SYMLINK+="input/yoga-touchscreen", TAG+="uaccess"'';
  }) ];
  home-manager.users.${config.yoga.user} = {
    systemd.user.services = {
      yoga-keyboard = service "Touch keyboard" "${import ./softkeys/keyboard.nix { inherit pkgs; }}/bin/wvkbd-mobintl --hidden -L 285 -H 340 -R 9 --fn 'Noto Sans 16' --bg 162435 --fg 304559 --fg-sp 456078 --press 257e82 --press-sp 257e82 --text f5fbff --text-sp f5fbff";
      yoga-gestures = service "Wacom touchscreen gestures" "${gestures}";
    };
  };
}
