{
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "monolisa";
  version = "2.016";

  src = ./fonts.tar.gz;
  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/fonts/truetype
    tar -xzf $src -C $out/share/fonts/truetype

    runHook postInstall
  '';

  meta = {
    description = "Programming Font with Ligatures and Cursives";
    homepage = "https://www.monolisa.dev/";
    license = lib.licenses.unfree;
  };
}
