{ pkgs }:
pkgs.kitty.overrideAttrs (old: {
  postPatch = (old.postPatch or "") + ''
    substituteInPlace glfw/wl_client_side_decorations.c \
      --replace-fail 'decs.metrics.top = 36;' 'decs.metrics.top = 50;' \
      --replace-fail 'hover_dark_bg = 0xff444444' 'hover_dark_bg = 0xff435674'
  '';
})
