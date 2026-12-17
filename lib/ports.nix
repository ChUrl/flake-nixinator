{lib, ...}: let
  # Standard / shared ports reused across multiple hosts.
  common = {
    ssh = 22;
    dns = 53;
    http = 80;
    https = 443;
    giteaSsh = 222;
    caddyAdmin = 2019;
    postgresql = 5432;
    nodeExporter = 9100;
    caddyMetrics = 9180;
    opencodeServer = 12345;
    wireguard = 51820;
  };

  # Ports of external / non-NixOS devices referenced in reverse proxies,
  # probes, and SSH port forwards.
  external = {
    http = common.http;
    https = common.https;
    dns = common.dns;
    synology = 5000;
    proxmox = 8006;
    amp = 8080;
    hass = 8123;
    marsMysql = 3306;
    marsCloudhost20 = 8006;
    marsCloudhost23Local = 8007;
    marsResultbrowser = 22941;
  };

  # Per-host port assignments. Every service, container mapping, Caddy vhost,
  # Prometheus scrape target, and firewall rule should reference this table
  # instead of repeating literal port numbers.
  hosts = {
    servenix = {
      tcp = {
        ssh = common.ssh;
        giteaSsh = common.giteaSsh;
        mailpitSmtp = 1025;
        caddyAdmin = common.caddyAdmin;
        immich = 2283;
        gitea = 3000;
        enteWeb = 3010;
        enteAlbums = 3011;
        enteApi = 3012;
        enteS3 = 3013;
        grafana = 3030;
        loki = 3100;
        tinymediamanager = 4000;
        fileflows = 5000;
        actual = 5006;
        formula11Web = 5173;
        formula12Web = 5174;
        postgresql = common.postgresql;
        bazarr = 6767;
        radarr = 7878;
        paperless = 8000;
        mailpitWeb = 8025;
        ntfy = 8042;
        nextcloud = 8080;
        kiwix = 8081;
        bentoPdf = 8082;
        cadvisor = 8083;
        sabnzbdMovies = 8084;
        sabnzbdShows = 8085;
        euroOffice = 8086;
        formula11Pb = 8090;
        formula12Pb = 8091;
        solidtime = 8095;
        jellyfin = 8096;
        jellyfinRewind = 8097;
        atuin = 8888;
        sonarr = 8989;
        caddyHttp = 9080;
        prometheus = 9090;
        alertmanager = 9093;
        lokiGrpc = 9096;
        nodeExporter = common.nodeExporter;
        blackboxExporter = 9115;
        snmpExporter = 9116;
        postgresExporter = 9187;
        pveExporter = 9221;
        processExporter = 9256;
        smokepingExporter = 9374;
        prowlarr = 9696;
        nvidiaGpuExporter = 9835;
        formula10 = 55555;
        scanopy = 60072;
        scanopyDaemon = 60073;
      };
      udp = {};
    };

    thinknix = {
      tcp = {
        ssh = common.ssh;
        dns = common.dns;
        caddyHttp = common.http;
        giteaSsh = common.giteaSsh;
        caddyHttps = common.https;
        caddyAdmin = common.caddyAdmin;
        adguardWeb = 3000;
        arcane = 3552;
        authelia = 9091;
        nodeExporter = common.nodeExporter;
        caddyMetrics = common.caddyMetrics;
      };
      udp = {
        dns = common.dns;
      };
    };

    vps = {
      tcp = {
        ssh = common.ssh;
        caddyHttp = common.http;
        giteaSsh = common.giteaSsh;
        caddyHttps = common.https;
        caddyAdmin = common.caddyAdmin;
        gatus = 8080;
        nodeExporter = common.nodeExporter;
        caddyMetrics = common.caddyMetrics;
        fail2banExporter = 9191;
        wireguardExporter = 9586;
      };
      udp = {
        wireguard = common.wireguard;
      };
    };

    nixinator = {
      tcp = {
        fail = 1111;
        mariadb = 3307;
        nixCache = 5000;
        devSvelte = 5173;
        ssh = 5432;
        devPocketbase = 8090;
        sdrangelMcp = 8092;
        nodeExporter = common.nodeExporter;
        smartctlExporter = 9633;
        nvidiaGpuExporter = 9835;
        obsidianRest = 27124;
        localsend = 53317;
      };
      udp = {
        fail = 1111;
        localsend = 53317;
      };
    };

    nixtop = {
      tcp = {
        ssh = common.ssh;
      };
      udp = {};
    };
  };

  # Returns a list of human-readable collision descriptions for a { name = port; } set.
  findCollisions = proto: portMap: let
    entries = lib.mapAttrsToList (name: port: {inherit name port;}) portMap;
    grouped = lib.groupBy (e: toString e.port) entries;
    dups = lib.filterAttrs (_: list: builtins.length list > 1) grouped;
  in
    lib.mapAttrsToList (
      port: list: "  ${port}/${proto}: ${lib.concatMapStringsSep ", " (e: e.name) list}"
    )
    dups;

  hostCollisions = hostname: let
    hostPorts = hosts.${hostname} or {tcp = {}; udp = {};};
  in
    (findCollisions "tcp" hostPorts.tcp) ++ (findCollisions "udp" hostPorts.udp);
in {
  inherit common external hosts hostCollisions;

  # Convenience direct accessors for host TCP/UDP ports:
  # e.g. mylib.ports.servenix.gitea, mylib.ports.vps.wireguard
  servenix = hosts.servenix.tcp // hosts.servenix.udp;
  thinknix = hosts.thinknix.tcp // hosts.thinknix.udp;
  vps = hosts.vps.tcp // hosts.vps.udp;
  nixinator = hosts.nixinator.tcp // hosts.nixinator.udp;
  nixtop = hosts.nixtop.tcp // hosts.nixtop.udp;
}
