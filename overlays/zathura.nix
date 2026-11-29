final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  zathuraPkgs = prev.zathuraPkgs.overrideScope (_inner: prevScope: {
    zathura_core = prevScope.zathura_core.overrideAttrs (old: {
      mesonFlags =
        (old.mesonFlags or [])
        ++ [
          "-Dtests-x11=disabled"
          "-Dtests-wayland=disabled"
        ];
    });
  });
}
