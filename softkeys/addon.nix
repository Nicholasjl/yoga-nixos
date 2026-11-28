{ pkgs }:
pkgs.stdenv.mkDerivation {
  pname = "fcitx5-yoga-softkeys";
  version = "1";
  dontUnpack = true;
  nativeBuildInputs = [ pkgs.pkg-config ];
  buildInputs = [ pkgs.fcitx5 ];
  buildPhase = ''
    $CXX -std=c++20 -O2 -fPIC -shared ${./fcitx.cpp} $(pkg-config --cflags --libs Fcitx5Module) -o libyogasoftkeys.so
  '';
  installPhase = ''
    install -Dm755 libyogasoftkeys.so $out/lib/fcitx5/libyogasoftkeys.so
    mkdir -p $out/share/fcitx5/addon
    cat > $out/share/fcitx5/addon/yogasoftkeys.conf <<'CONF'
[Addon]
Name=Yoga on-screen keyboard
Type=SharedLibrary
Library=libyogasoftkeys
Category=Module
OnDemand=False

[Addon/Dependencies]
0=dbus
CONF
  '';
}
