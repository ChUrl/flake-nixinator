{
  pkgs,
  config,
  lib,
  mylib,
  ...
}: let
  inherit (config.systemmodules) bootloader;
  isEfi = bootloader.loader != "grub";
in {
  options.systemmodules.bootloader = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf bootloader.enable (lib.mkMerge [
    {
      boot.loader.timeout = bootloader.timeout;
    }
    (lib.mkIf isEfi {
      boot.loader.efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = bootloader.systemd-boot.bootDevice;
      };
    })
    (lib.mkIf (bootloader.loader == "systemd-boot") {
      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = bootloader.configurationLimit;
        editor = false;
        consoleMode = "max";
      };
    })
    (lib.mkIf (bootloader.loader == "grub") {
      boot.loader.grub = {
        enable = true;
        useOSProber = true;
        device = bootloader.grub.bootDevice;
      };
    })
    (lib.mkIf (bootloader.loader == "lanzaboote") {
      environment.systemPackages = with pkgs; [
        sbctl
      ];

      boot.lanzaboote = {
        enable = true;
        configurationLimit = bootloader.configurationLimit;
        autoGenerateKeys.enable = true;

        # WARN: Needs persistent /var/lib/auto-cryptenroll
        autoEnrollKeys = {
          enable = true;
          includeMicrosoftKeys = true;
        };

        # WARN: Make sure to persist this if using impermanence!
        pkiBundle = "/var/lib/sbctl";
      };

      systemmodules.impermanence.directories = [
        "/etc/secureboot"
        "/var/lib/auto-cryptenroll" # autoEnrollKeys
        "/var/lib/sbctl" # pkiBundle
      ];
    })
  ]);
}
