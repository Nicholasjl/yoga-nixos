{ pkgs }:
pkgs.wvkbd.overrideAttrs (old: {
  patches = (old.patches or []) ++ [ ./wvkbd.patch ];
  postPatch = (old.postPatch or "") + ''
    cp ${./bridge.h} yoga-bridge.h
  '';
})
