{ config, pkgs, ... }:
let
  papirus = "${pkgs.papirus-icon-theme}/share/icons/Papirus/48x48";
  desktop = package: id: icon: pkgs.runCommand "${id}-desktop-icon" {} ''
    sed 's|^Icon=.*|Icon=${icon}|' ${package}/share/applications/${id}.desktop > "$out"
  '';
in {
  home-manager.users.${config.yoga.user}.xdg.dataFile = {
    "applications/brave-browser.desktop".source = desktop pkgs.brave "brave-browser" "${pkgs.brave}/share/icons/hicolor/256x256/apps/brave-browser.png";
    "applications/org.gnome.Nautilus.desktop".source = desktop pkgs.nautilus "org.gnome.Nautilus" "${papirus}/places/folder-blue.svg";
    "applications/kitty.desktop".source = desktop pkgs.kitty "kitty" "${papirus}/apps/utilities-terminal.svg";
  };
}
