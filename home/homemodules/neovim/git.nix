{...}: {
  plugins = {
    codediff = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["CodeDiff"];
      };
    };

    unified = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["Unified"];
      };
    };
  };
}
