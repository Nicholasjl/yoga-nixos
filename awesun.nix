{ pkgs, ... }:
let
  awesun = pkgs.stdenv.mkDerivation {
    pname = "awesun";
    version = "16.6.0.32198";
    src = pkgs.fetchurl {
      url = "https://dw.oray.com/sl/linux/awesun_16.6.0.32198_amd64.deb";
      hash = "sha256-dtLVNEE6WKi79cV3teYXjj6vimhTBMAnrwL6TpItVjk=";
    };
    nativeBuildInputs = with pkgs; [ autoPatchelfHook makeWrapper dpkg ];
    buildInputs = with pkgs; [
      stdenv.cc.cc.lib gtk3 glib cairo pango gdk-pixbuf at-spi2-core
      libdrm libepoxy libnotify libuuid libxcrypt-legacy fontconfig zlib
      libice libsm libx11 libxcb libxcursor libxext libxfixes libxi
      libxinerama libxkbcommon libxrandr libxrender libxtst
    ];
    runtimeDependencies = with pkgs; [ webkitgtk_4_1 libayatana-appindicator libpulseaudio alsa-lib libGL ];
    dontUnpack = true;
    dontStrip = true;
    installPhase = ''
      dpkg-deb -x "$src" unpacked
      mkdir -p "$out/libexec" "$out/bin" "$out/share/applications"
      cp -r unpacked/usr/local/awesun "$out/libexec/"
      cp unpacked/usr/share/applications/awesun.desktop "$out/share/applications/"
      substituteInPlace "$out/share/applications/awesun.desktop" \
        --replace-fail "Exec=/usr/local/awesun/awesun" "Exec=$out/bin/awesun" \
        --replace-fail "Icon=/usr/local/awesun/awesun.png" "Icon=$out/libexec/awesun/awesun.png"
      makeWrapper "$out/libexec/awesun/awesun" "$out/bin/awesun" \
        --set GDK_BACKEND x11 --prefix XDG_DATA_DIRS : "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
    '';
  };
in {
  environment.systemPackages = [ awesun pkgs.xwayland-satellite ];
  systemd.tmpfiles.rules = [
    "L+ /usr/local/awesun - - - - ${awesun}/libexec/awesun"
    "d /var/log/awesun 0770 root users -"
    "f /etc/orayconfig.conf 0644 root root -"
  ];
  systemd.services.runawesun = {
    description = "AweSun desktop client service";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${awesun}/libexec/awesun/bin/awesun_daemon -m server -name awesun";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
