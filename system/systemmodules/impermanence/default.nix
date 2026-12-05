{
  config,
  lib,
  mylib,
  username,
  pkgs,
  ...
}: let
  inherit (config.systemmodules) impermanence;

  # Paths owned by a home-manager module: HM modules can't set system options,
  # so they declare them in homemodules.impermanence and are folded in here.
  hmConfig = config.home-manager.users.${username} or {};
  hmPersistDirectories = hmConfig.homemodules.impermanence.directories or [];
in {
  options.systemmodules.impermanence = import ./options.nix {
    inherit lib mylib config username;
  };

  config = let
    # NOTE: Setting user/group/mode only has an effect if the
    #       directory is created by impermanence!
    m777 = "u=rwx,g=rwx,o=rwx";
    m755 = "u=rwx,g=rx,o=rx";
    m711 = "u=rwx,g=x,o=x";
    m700 = "u=rwx,g=,o=";
    m644 = "u=rw,g=r,o=r";
    m600 = "u=rw,g=,o=";
    m444 = "u=r,g=r,o=r";

    mkDir = user: directory: mode: {
      inherit directory mode;
      user = config.users.users.${user}.name;
      group = config.users.users.${user}.group;
    };

    mkFile = file: {
      inherit file;
    };

    mkRDir = mkDir "root";
    mkUDir = mkDir username;

    hmDirectories = builtins.map (directory: mkUDir directory m755) hmPersistDirectories;
  in
    lib.mkIf impermanence.enable {
      environment.persistence.${impermanence.persistPath} = {
        hideMounts = false; # Sets x-gvfs-hide option

        files = [
          (mkFile "/etc/adjtime")
          (mkFile "/etc/machine-id")
        ];

        # Paths used by modules are declared in the respective module, see
        # systemmodules.impermanence.directories.
        directories =
          [
            # impermanence / host state without a module
            (mkRDir "/usr/systemd-placeholder" m755) # https://github.com/nix-community/impermanence/issues/253
            (mkRDir "/var/db/sudo" m711)
            (mkRDir "/var/lib/bluetooth" m755) # Created by the hardware config
            (mkRDir "/var/lib/nixos" m755)
            (mkRDir "/var/lib/systemd" m755)
            (mkRDir "/var/tmp" m777)
          ]
          ++ impermanence.directories;

        users.${username} = {
          files = [
            # NOTE: Don't put files generated/linked by HM here (they're already managed)

            # TODO: Specifying files here (e.g. .config/QtProject.conf) doesn't seem to work
            #       They won't get mounted, also they can't be unmounted (because they're not mounted),
            #       which leads to /home not being unmounted correctly during shutdown...
          ];

          directories =
            [
              # Home directory
              # NOTE: Documents, NixFlake, Notes, Pictures, Projects and Public
              #       live inside .nextcloud (the Nextcloud sync root) now. The
              #       names in $HOME are symlinks into it, created by the
              #       activation script in home/christoph/nixinator.
              (mkUDir "Downloads" m755)
              (mkUDir "GitRepos" m755)
              (mkUDir "Videos" m755)

              # Secrets
              (mkUDir ".gnupg" m700)
              (mkUDir ".secrets" m700)
              (mkUDir ".ssh" m700)

              # State of nix and systemd in the home directory. Everything
              # else is declared by the module that owns it, see
              # homemodules.impermanence and systemmodules.impermanence.
              (mkUDir ".config/impermanence" m755) # fdignore files for newroot/newhome
              (mkUDir ".local/share/nix" m755)
              (mkUDir ".local/share/systemd" m755)
              (mkUDir ".local/state/nix" m755)
            ]
            ++ hmDirectories
            ++ impermanence.userDirectories;
        };
      };

      # Add some helper scripts to identify files that might need persisting
      environment.systemPackages = let
        base = {
          "root" = "/";
          "home" = "/home/${username}";
        };
        ignore = {
          "root" = "/home/${username}/.config/impermanence/fdignore-root";
          "home" = "/home/${username}/.config/impermanence/fdignore-home";
        };
        move = {
          "root" = ''${impermanence.persistPath}/$(dirname {})'';
          "home" = ''${impermanence.persistPath}/home/${username}/$(dirname {})'';
        };

        mkHeader = "Press CTRL-R to reload, CTRL-M to move, CTRL-I to ignore file";
        mkPreview = mode: ''bat --color=always --theme=ansi --style=numbers --line-range=:100 "${base.${mode}}/{}"'';
        mkReload = mode: ''sudo fd --one-file-system --type f --hidden --base-directory "${base.${mode}}" --ignore-file "${ignore.${mode}}"'';
        mkIgnore = mode: ''echo {} >> "${ignore.${mode}}"'';
        mkMove = mode: ''sudo mkdir -p "${move.${mode}}" && sudo mv "${base.${mode}}/{}" "${move.${mode}}"'';

        mkScript = mode: ''
          ${mkReload mode} | \
          fzf \
            --header "${mkHeader}" \
            --preview '${mkPreview mode}' \
            --bind 'ctrl-r:reload(${mkReload mode})' \
            --bind 'ctrl-i:execute(${mkIgnore mode})' \
            --bind 'ctrl-m:execute(${mkMove mode})'
        '';

        newroot = pkgs.writeShellScriptBin "newroot" (mkScript "root");
        newhome = pkgs.writeShellScriptBin "newhome" (mkScript "home");

        # Compare what actually exists under /persist against every path
        # declared in environment.persistence (plus directPaths).
        persistCfg = config.environment.persistence.${impermanence.persistPath};
        userCfgs = builtins.attrValues persistCfg.users;
        declaredPaths = lib.unique (
          (map (d: d.dirPath) persistCfg.directories)
          ++ (map (f: f.filePath) persistCfg.files)
          ++ (lib.concatMap (u: map (d: d.dirPath) u.directories) userCfgs)
          ++ (lib.concatMap (u: map (f: f.filePath) u.files) userCfgs)
          ++ (map (p: lib.removePrefix impermanence.persistPath p) impermanence.directPaths)
        );
        declaredJson = pkgs.writeText "impermanence-declared-paths.json" (builtins.toJSON declaredPaths);
        oldpersist = pkgs.writeShellScriptBin "oldpersist" ''
          exec ${lib.getExe pkgs.python3} ${./oldpersist.py} \
            --persist-root ${lib.escapeShellArg impermanence.persistPath} \
            --declared-json ${lib.escapeShellArg declaredJson} \
            --fzf ${lib.escapeShellArg (lib.getExe pkgs.fzf)} \
            --eza ${lib.escapeShellArg (lib.getExe pkgs.eza)} \
            --bat ${lib.escapeShellArg (lib.getExe pkgs.bat)} \
            "$@"
        '';
      in [
        newroot
        newhome
        oldpersist
      ];

      # TODO: Is this fixed with filesystems."/home".neededForBoot = true?
      # NOTE: This is REQUIRED for HM activation!
      #       Otherwise the home directory won't be writable!
      #       The home subvolume is recreated on every boot, so it belongs
      #       to root. The directory itself needs the ownership fix, everything
      #       below it is a bind mount whose ownership comes from /persist.
      #       NOT recursive, so chown -R doesn't walk through every bind
      #       mount in /persist and into the network mounts.
      systemd.services."impermanence-fix-home-ownership" = let
        homeDir = "/home/${username}";
        homeUser =
          builtins.toString
          config.users.users.${username}.uid;
        homeGroup =
          builtins.toString
          config.users.groups.${config.users.users.${username}.group}.gid;
      in {
        description = "Fix impermanent home ownership";
        wantedBy = ["home-manager-${username}.service"];
        before = ["home-manager-${username}.service"];
        after = ["home.mount"];
        partOf = ["home.mount"];
        serviceConfig.Type = "oneshot";

        script = ''
          if [[ -d ${homeDir} ]]; then
            chown ${homeUser}:${homeGroup} ${homeDir}
            echo "Set ownership for ${homeDir} to ${homeUser}:${homeGroup}"
          else
            echo "ERROR: Home ${homeDir} does not exist!"
            exit 1
          fi
        '';
      };

      # Because we have a LUKS encrypted drive we retire the previous root and
      # home subvolumes from the initrd. Nothing is deleted here.
      boot.initrd.systemd.services.impermanence-btrfs-cleanup = let
        mountDir = "/btrfs_tmp";
        inherit (impermanence) btrfsDevice cryptsetupUnit;

        # Retire one ephemeral subvolume and create a fresh one in its place.
        recordGeneration = subvol: ''
          if [[ -e ${mountDir}/${subvol} ]]; then
            mkdir -p ${mountDir}/old_${subvol}s

            timestamp=$(date -u --date="@$(stat -c %Y ${mountDir}/${subvol})" +%Y-%m-%dT%H:%M:%SZ)
            target="${mountDir}/old_${subvol}s/$timestamp"
            # A generation that was never written to can share a timestamp with
            # the next one, so make the name unique instead of failing.
            n=1
            while [[ -e $target ]]; do
              target="${mountDir}/old_${subvol}s/$timestamp.$n"
              n=$((n + 1))
            done

            mv ${mountDir}/${subvol} "$target"
            # Best effort: never fail the boot over a cosmetic attribute.
            btrfs property set -ts "$target" ro true \
              || echo "WARNING: could not mark $target read-only"
            echo "Archived previous ${subvol} subvolume as $target"
          fi

          btrfs subvolume create ${mountDir}/${subvol}
          echo "Created new ${subvol} subvolume"
        '';
      in {
        description = "Retire ephemeral btrfs subvolumes (impermanence)";
        wantedBy = ["initrd.target"];
        requires = lib.optional (cryptsetupUnit != null) cryptsetupUnit;
        after = (lib.optional (cryptsetupUnit != null) cryptsetupUnit) ++ ["local-fs-pre.target"];
        before = ["sysroot.mount"];
        unitConfig.DefaultDependencies = false;
        serviceConfig = {
          Type = "oneshot";
          # Creating a subvolume on a multi-TB filesystem can take longer than
          # the default 90s.
          TimeoutStartSec = "10min";
        };

        script = ''
          mkdir -p ${mountDir}
          mount -o subvol=/ ${btrfsDevice} ${mountDir}
          trap 'umount -l ${mountDir} || true' EXIT

          if [[ ! -e ${mountDir}/persist ]]; then
            echo "${mountDir}/persist doesn't exist, aborting..."
            exit 0
          fi

          ${lib.concatMapStringsSep "\n" recordGeneration impermanence.ephemeralSubvolumes}
        '';
      };

      # Pruning the old subvolumes happens later in boot. Deleting a retired
      # home/root subvolume can take a while, and a failure here shouldn't
      # cause a boot failure.
      systemd.services."impermanence-prune-generations" = {
        description = "Prune retired impermanence btrfs subvolumes";
        unitConfig.RequiresMountsFor = [impermanence.btrfsMountPath];
        path = [pkgs.btrfs-progs pkgs.coreutils];
        serviceConfig = {
          Type = "oneshot";
          Nice = 19;
          IOSchedulingClass = "idle";
        };

        script = let
          retention = toString impermanence.generationRetentionDays;
          archiveDirs =
            lib.concatMapStringsSep " "
            (subvol: "${impermanence.btrfsMountPath}/old_${subvol}s ${impermanence.persistPath}/old_${subvol}s")
            impermanence.ephemeralSubvolumes;
        in ''
          retention_days=${retention}
          cutoff=$(( $(date +%s) - retention_days * 86400 ))

          for dir in ${archiveDirs}; do
            [[ -d $dir ]] || continue

            for entry in "$dir"/*; do
              [[ -e $entry ]] || continue

              # Only touch entries we created ourselves (timestamped names).
              # New names are 2026-10-31T12:34:56Z[.N], older ones (archived
              # under /persist) are 2026-10-9_12:34:56.
              name=$(basename "$entry")
              stamp=''${name%%.*}
              stamp=''${stamp//_/ }
              created=$(date -d "$stamp" +%s 2>/dev/null) || continue
              (( created < cutoff )) || continue

              # Never recurse into anything that is not a subvolume, see
              # https://github.com/nix-community/impermanence/issues/258
              if [[ $(stat -c %i "$entry") -ne 256 ]]; then
                echo "WARNING: $entry is not a btrfs subvolume, skipping"
                continue
              fi

              # The retire script marks each generation read-only, and a
              # subvolume can only be deleted while its parent is writable.
              # Clearing the flag on the archive itself is enough: nested
              # subvolumes (systemd's srv, var/lib/machines, ...) are always
              # created writable, so --recursive can remove them afterwards.
              btrfs property set -ts "$entry" ro false

              echo "Deleting $entry"
              btrfs subvolume delete --recursive "$entry"
            done
          done
        '';
      };

      systemd.timers."impermanence-prune-generations" = {
        wantedBy = ["timers.target"];
        timerConfig = {
          OnCalendar = "daily";
          Persistent = true;
          RandomizedDelaySec = "1h";
        };
      };
    };
}
