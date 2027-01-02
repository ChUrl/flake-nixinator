{
  config,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.systemmodules) desktopportal;
in {
  options.systemmodules.desktopportal = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf desktopportal.enable {
    xdg = {
      portal = {
        enable = true;
        xdgOpenUsePortal = true;
        wlr.enable = true;

        # TODO: Replace lib.optional(s) throughout the config with mkMerge
        config = lib.mkMerge [
          {
            # https://discourse.nixos.org/t/clicked-links-in-desktop-apps-not-opening-browers/29114/26
            common.default = ["*"];
          }

          (lib.mkIf desktopportal.termfilechooser.enable {
            common."org.freedesktop.impl.portal.FileChooser" = ["termfilechooser"];
          })

          (lib.mkIf desktopportal.niri.enable {
            niri.default = lib.mkForce ["gnome" "gtk"];
          })

          (lib.mkIf (desktopportal.niri.enable && desktopportal.termfilechooser.enable) {
            niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce ["termfilechooser"];
          })
        ];

        extraPortals = with pkgs;
          lib.mkMerge [
            [
              xdg-desktop-portal-gtk # Fallback
            ]

            (lib.mkIf desktopportal.termfilechooser.enable [
              xdg-desktop-portal-termfilechooser # Filechooser using yazi
            ])
          ];
      };
    };

    # Required for xdg-desktop-portal-gnome's GlobalShortcuts confirmation dialog (D-Bus activated)
    services.dbus.packages = lib.mkIf desktopportal.niri.enable [
      pkgs.gnome-control-center
    ];
  };
}
