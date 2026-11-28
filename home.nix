{ config, ... }: {
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.users.${config.yoga.user} = { pkgs, ... }: {
    home.stateVersion = "26.05";
    home.packages = [ pkgs.ghostty pkgs.fish pkgs.tmux ];
    xdg.configFile."ghostty/config.ghostty".text = ''
      command = ${pkgs.fish}/bin/fish
      theme = TokyoNight Night
      window-decoration = client
      gtk-titlebar = true
      gtk-titlebar-style = tabs
      window-theme = ghostty
      window-padding-x = 10
      window-padding-y = 6
    '';
    xdg.configFile."tmux/tmux.conf".text = ''
      set -g default-shell ${pkgs.fish}/bin/fish
      set -g mouse on
    '';
    xdg.configFile."waybar/tablet.json".source = ./tablet.json;
    xdg.configFile."niri/config.kdl".source = pkgs.runCommand "yoga-niri-config" {} ''
      sed -e 's/alacritty/ghostty/g' -e '/^spawn-at-startup "waybar"/d' -e 's/spawn "fuzzel"/spawn "noctalia-shell" "ipc" "call" "launcher" "toggle"/' -e 's/#7fc8ff/#8dddcf/g' ${pkgs.niri.doc}/share/doc/niri/default-config.kdl > "$out"
      substituteInPlace "$out" --replace-fail "Run an Application: fuzzel" "应用菜单"
      substituteInPlace "$out" --replace-fail "    gaps 16" "    gaps 4"
      cat >> "$out" <<'KDL'

xwayland-satellite {
    path "${pkgs.xwayland-satellite}/bin/xwayland-satellite"
}

output "eDP-1" {
    scale 2
}
KDL
    '';
    systemd.user.services.yoga-rotation = {
      Unit = { Description = "Rotate the Yoga display while folded"; PartOf = [ "yoga-tablet.service" "graphical-session.target" ]; };
      Service = {
        ExecStart = "${pkgs.iio-niri}/bin/iio-niri listen -m eDP-1";
        Restart = "always";
        RestartSec = 4;
      };
    };
    systemd.user.services.yoga-tablet = {
      Unit = { Description = "Yoga tablet mode switch"; PartOf = [ "graphical-session.target" ]; };
      Service = {
        ExecStart = "${pkgs.python3.withPackages (ps: [ ps.evdev ])}/bin/python3 ${./tablet.py}";
        Environment = "PATH=${pkgs.lib.makeBinPath [ pkgs.waybar pkgs.niri pkgs.iio-niri pkgs.kitty pkgs.brave ]}:/run/current-system/sw/bin";
        Restart = "on-failure";
        RestartSec = 3;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
    xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
      patch:
        __include: rime_ice_suggestion:/
        schema_list:
          - schema: double_pinyin_flypy
          - schema: rime_ice
          - schema: t9
          - schema: double_pinyin
          - schema: double_pinyin_abc
          - schema: double_pinyin_mspy
          - schema: double_pinyin_sogou
          - schema: double_pinyin_ziguang
          - schema: double_pinyin_jiajia
    '';
    xdg.configFile."fcitx5/profile".text = ''
      [Groups/0]
      Name=Default
      Default Layout=us
      DefaultIM=rime
      [Groups/0/Items/0]
      Name=keyboard-us
      [Groups/0/Items/1]
      Name=rime
      [GroupOrder]
      0=Default
    '';
  };
}
