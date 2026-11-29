{
  config,
  nixosConfig,
  lib,
  mylib,
  pkgs,
  ...
}: let
  inherit (config.homemodules) ssh color;
in {
  options.homemodules.ssh = import ./options.nix {inherit lib mylib;};

  config = lib.mkIf ssh.enable {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;

      settings = let
        mkSyslab = name: {
          "syslab${name}" = {
            User = "smchurla";
            HostName = "syslab${name}.cs.tu-dortmund.de";
            ServerAliveInterval = 60;
            ProxyJump = "mars";
          };
        };

        # Hosts of the private infrastructure. Hosts that reach a completely
        # different set of machines (e.g. wslren with the hwaci hosts) disable
        # them with homemodules.ssh.sharedHosts = false.
        sharedHosts =
          {
            "opnsense" = {
              User = "christoph";
              HostName = "192.168.86.5";
            };
            "pve" = {
              User = "root";
              HostName = "192.168.86.4";
            };
            "pvf" = {
              User = "root";
              HostName = "192.168.86.13";
            };
            "synology" = {
              User = "christoph";
              HostName = "192.168.86.15";
            };
            "nixinator" = {
              # We don't connect from nixinator to itself, only from the outside:
              # jump through the VPS, because fail2ban is running there.
              # If we'd tunnel the ssh port (haproxy like before), fail2ban would
              # not work because nixinator only sees 10.10.10.1
              User = "christoph";
              HostName = "192.168.86.50";
              Port = mylib.ports.nixinator.ssh;
              ProxyJump = "vps";
            };
            "servenix" = {
              User = "christoph";
              HostName = "servenix.chriphost.gay";
            };
            "thinknix" = {
              User = "christoph";
              HostName = "thinknix.chriphost.gay";
            };
            # "ionos" = {
            #   # Old VPS (Fuck IONOS)
            #   User = "root";
            #   HostName = "212.227.233.241";
            # };
            "truenas" = {
              User = "truenas_admin";
              HostName = "192.168.86.20";
            };
            "vps" = {
              # New VPS (Hetzner)
              User = "christoph";
              HostName = "vps.chriphost.gay";
            };
            "mars" = {
              User = "smchurla";
              HostName = "mars.cs.tu-dortmund.de";
              ServerAliveInterval = 60;
              LocalForward = [
                {
                  # Resultbrowser
                  bind.port = mylib.ports.external.marsResultbrowser;
                  host.address = "127.0.0.1";
                  host.port = mylib.ports.external.marsResultbrowser;
                }
                {
                  # Mysql
                  bind.port = mylib.ports.external.marsMysql;
                  host.address = "127.0.0.1";
                  host.port = mylib.ports.external.marsMysql;
                }
                {
                  # ProxMox
                  bind.port = mylib.ports.external.marsCloudhost20;
                  host.address = "cloudhost20.cs.tu-dortmund.de";
                  host.port = mylib.ports.external.proxmox;
                }
                {
                  # ProxMox
                  bind.port = mylib.ports.external.marsCloudhost23Local;
                  host.address = "cloudhost23.cs.tu-dortmund.de";
                  host.port = mylib.ports.external.proxmox;
                }
              ];
            };
          }
          // lib.mergeAttrsList (builtins.map mkSyslab [
            "01"
            "02"
            "03"
            "04"
            "05"
            "06"
            "07"
            "08"
            "09"
            "10"
            "11"
            "12"
            "13"
            "14"
            "15"
            "16"
          ]);
      in
        {
          "*" = {
            ForwardAgent = false;
            AddKeysToAgent =
              if pkgs.stdenv.hostPlatform.isLinux
              then "no"
              else "yes"; # Don't have keychain on darwin
            Compression = true;
            ServerAliveInterval = 0;
            ServerAliveCountMax = 3;
            HashKnownHosts = false;
            UserKnownHostsFile = "~/.ssh/known_hosts";
            ControlMaster = "no";
            ControlPath = "~/.ssh/master-%r@%n:%p";
            ControlPersist = "no";
          };
        }
        // lib.optionalAttrs ssh.sharedHosts sharedHosts
        // ssh.extraHosts;
    };
  };
}
