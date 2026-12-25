{...}: {
  # Shared UID/GID 3000 matching the TrueNAS NFS exports (/media/Movie,
  # /media/Show, ...) and the old container PUID/PGID. Used by jellyfin,
  # sonarr, radarr, bazarr, and sabnzbd so atomic renames and permissions
  # work cleanly across all of them.
  users.groups.media.gid = 3000;
  users.users.media = {
    isSystemUser = true;
    group = "media";
    uid = 3000;
  };
}
