{...}: {
  plugins = {
    gitsigns = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings = {
          event = ["BufReadPost" "BufNewFile"];
          cmd = ["Gitsigns"];
        };
      };
      settings = {
        numhl = false;
        linehl = false;
        current_line_blame = true;
        current_line_blame_opts.delay = 50;
      };
    };

    diffview = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.cmd = ["DiffviewOpen"];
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
