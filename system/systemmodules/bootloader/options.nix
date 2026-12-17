{
  lib,
  ...
}: {
  enable = lib.mkEnableOption "Enable boot loader configuration";

  loader = lib.mkOption {
    type = lib.types.enum [
      "grub"
      "systemd-boot"
      "lanzaboote"
    ];
    description = "What boot loader to use";
    example = "systemd-boot";
    default = "systemd-boot";
  };

  timeout = lib.mkOption {
    type = lib.types.int;
    default = 10;
    description = "Bootloader menu timeout in seconds.";
  };

  configurationLimit = lib.mkOption {
    type = lib.types.ints.positive;
    default = 3;
    description = "Maximum number of generations kept in systemd-boot / lanzaboote (sized for a 512MB /boot).";
  };

  systemd-boot.bootDevice = lib.mkOption {
    type = lib.types.str;
    description = "The path to the EFI system partition";
    example = "/boot";
    default = "/boot";
  };

  grub.bootDevice = lib.mkOption {
    type = lib.types.str;
    description = "The block device for BIOS GRUB installation";
    example = "/dev/sda";
    default = "/dev/sda";
  };
}
