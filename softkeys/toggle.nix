{ pkgs }:
pkgs.writeShellApplication {
  name = "yoga-toggle-ime";
  runtimeInputs = [ pkgs.systemd ];
  text = ''
    rime() {
      busctl --user --timeout=2s call org.fcitx.Fcitx5 /rime org.fcitx.Fcitx.Rime1 "$@"
    }
    if [[ "$(fcitx5-remote -n)" == rime && "$(rime IsAsciiMode)" == "b false" ]]; then
      fcitx5-remote -c
    else
      fcitx5-remote -o
      fcitx5-remote -s rime
      rime SetAsciiMode b false
    fi
  '';
}
