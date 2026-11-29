{
  lib,
  mylib,
  username,
  ...
}: let
  inherit (lib) mkEnableOption mkOption types;
in {
  enable = mkEnableOption "remote builds on nixinator and its binary cache";

  builderHost = mkOption {
    type = types.str;
    default = "192.168.86.50";
    description = "Address of the build machine (nixinator).";
  };

  builderPort = mkOption {
    type = types.port;
    default = mylib.ports.nixinator.ssh;
    description = "SSH port of the build machine (nixinator's sshd).";
  };

  builderAlias = mkOption {
    type = types.str;
    default = "nixbuilder";
    description = "SSH host alias used for the builder (declared in ssh_config).";
  };

  builderPublicKey = mkOption {
    type = types.str;
    default = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDW4Nh5aMri1hzoxOwvmEpR5L5UfG3GatL4Cl1tW15uW";
    description = "SSH host public key of the build machine (`ssh-keyscan`).";
  };

  systems = mkOption {
    type = types.listOf types.str;
    default = ["x86_64-linux"];
    description = "Platforms the remote builder can build for.";
  };

  sshUser = mkOption {
    type = types.str;
    default = username;
    description = "User used to connect to the builder. Must be in its trusted-users.";
  };

  cacheUrl = mkOption {
    type = types.str;
    default = "http://192.168.86.50:${toString mylib.ports.nixinator.nixCache}";
    description = "Binary cache served by the builder.";
  };

  cachePublicKey = mkOption {
    type = types.str;
    default = "nixinator-cache-1:JTE74WSNp+9VplHVxBfT3lQHCUP2sgUmKB6vJx+hGHA=";
    description = "Public signing key of that cache.";
  };

  maxJobs = mkOption {
    type = types.ints.positive;
    default = 8;
    description = "Concurrent jobs on the builder.";
  };

  speedFactor = mkOption {
    type = types.ints.positive;
    default = 4;
    description = "Relative speed of the builder.";
  };

  supportedFeatures = mkOption {
    type = types.listOf types.str;
    default = [
      "nixos-test"
      "benchmark"
      "big-parallel"
      "kvm"
    ];
    description = "Features the builder supports.";
  };
}
