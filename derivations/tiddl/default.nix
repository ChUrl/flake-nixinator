{
  lib,
  python314Packages,
}:
python314Packages.buildPythonApplication rec {
  pname = "tiddl";
  version = "3.4.3";
  pyproject = true;

  src = python314Packages.fetchPypi {
    inherit pname version;
    hash = "sha256-45KHNS1IP59DsH8i2uQ7sua6T21vW/Yw1PQg55jzLGs=";
  };

  dontCheckRuntimeDeps = true;

  build-system = with python314Packages; [
    poetry-core
    setuptools
  ];

  dependencies = with python314Packages; [
    aiofiles
    aiohttp
    m3u8
    mutagen
    pydantic
    requests
    requests-cache
    typer
  ];

  meta = {
    description = "TIDAL media downloader";
    homepage = "https://pypi.org/project/tiddl/";
    license = lib.licenses.mit;
    mainProgram = "tiddl";
  };
}
