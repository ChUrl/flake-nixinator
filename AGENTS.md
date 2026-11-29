# AGENTS.md

## Common Commands

```bash
# Preferred shorthand (nh must be enabled in config)
nh os switch   # rebuild and switch
nh os boot     # new boot entry without switching

# Direct nixos-rebuild (fallback)
sudo nixos-rebuild switch --flake .#nixinator
sudo nixos-rebuild switch --flake .#nixtop
sudo nixos-rebuild switch --flake .#servenix
sudo nixos-rebuild switch --flake .#thinknix
sudo nixos-rebuild switch --flake .#vps
sudo nixos-rebuild switch --flake .#wslix
sudo nixos-rebuild switch --flake .#wslren
sudo darwin-rebuild switch --flake .#darwinix

# Validate flake without building
nix flake check
```

## MCP Tools

The **nixos** MCP server is available and should be used for any Nix-related lookups instead of `nix search` or manual web searches. It queries live APIs (search.nixos.org, NixHub, FlakeHub) and is more current than training data.

```
# Common intents
nix {"action":"info","query":"<pkg>","channel":"unstable"}      # package info
nix {"action":"search","query":"<term>","type":"options"}       # NixOS options
nix {"action":"search","source":"home-manager","query":"<term>"} # HM options
nix {"action":"cache","query":"<pkg>"}                          # binary cache status
nix_versions {"package":"<attr>","version":"<ver>"}             # commit that shipped a version
```

## Architecture

This is a multi-host NixOS/nix-darwin flake. Home-manager runs **as a NixOS module** — not standalone. A single `nixos-rebuild switch` rebuilds system and user config together. The HM config can access the system config via the `nixosConfig` special arg.

### Hosts

| Host | Type | Notes |
|------|------|-------|
| `nixinator` | Desktop (x86_64) | Primary machine; disko, lanzaboote, impermanence |
| `nixtop` | Laptop (x86_64) | Intel GPU, NetworkManager, iwd |
| `servenix` | Server (x86_64) | Headless; runs native + OCI container services and monitoring stack |
| `thinknix` | Server (x86_64) | Headless; LAN TLS reverse proxy (Caddy), Authelia, AdGuard Home, Arcane |
| `vps` | VPS (x86_64) | Headless; public ingress Caddy, WireGuard tunnel, Gatus, fail2ban |
| `darwinix` | macOS (aarch64) | Darwin-specific configuration |
| `wslix` | WSL2 (x86_64) | NixOS-WSL on the home machine; NFS media shares, private ssh hosts, NVIDIA adapter |
| `wslren` | WSL2 (x86_64) | NixOS-WSL on the work machine; R-Car xOS/QNX, Claude MCP, hwaci ssh hosts, Intel adapter |

Both WSL hosts share `system/wsl` + `home/christoph/wsl`; each uses
`systemmodules.sops-nix` with `useSharedSecrets = false` and its own
`sopsFile = ./secrets.yaml`.

### Config Layering (resolved in this order)

1. **Global defaults** — `system/default.nix` / `home/christoph/default.nix`
2. **Host overrides** — `system/<hostname>/default.nix` / `home/christoph/<hostname>/default.nix`
3. **Hardware** — `system/<hostname>/hardware-configuration.nix` (auto-generated, **do not hand-edit**)

The builder (`lib/nixos.nix`: `mkNixosConfigWithHomeManagerModule`) wires these together.

### Special Args

Injected into **all system and HM modules**:
`inputs` `system` `hostname` `mylib` `username` `publicKeys` `headless`

Use `headless` (boolean) to gate anything graphical. Use `mylib.<fn>` instead of reimplementing helpers.

### Module System

Three hierarchies, identical pattern:

| Scope | Path | Option prefix |
|-------|------|---------------|
| System | `system/systemmodules/<name>/` | `systemmodules.<name>.*` |
| Server services | `system/services/nixos/<name>/` | `systemmodules.<name>.*` |
| Home-manager | `home/homemodules/<name>/` | `homemodules.<name>.*` |

**System modules** — `system/systemmodules/<name>/`
- `options.nix` — declares `systemmodules.<name>.*` options
- `default.nix` — imports `./options.nix`, implements `lib.mkIf <name>.enable { ... }`

These are OS-level modules shared by all Linux hosts (boot, network, ssh, sops,
restic, docker runtime, …). Imported once via `system/systemmodules/default.nix`.

**Server services** — `system/services/nixos/`
- optioned modules (`caddy/`, `authelia/`, `monitoring/`) use `options.nix` + `default.nix` under `systemmodules.<name>.*` (imported globally via `system/services/nixos/default.nix`)
- single-host native services (`actual.nix`, `adguard.nix`, `gatus.nix`, `gitea.nix`, `immich.nix`, `jellyfin.nix`, `kiwix.nix`, `mailpit.nix`, `nextcloud.nix`, `ntfy.nix`, `paperless.nix`, ...) are flat files imported directly by the host that runs them

**Home-manager modules** — `home/homemodules/<name>/`
- `options.nix` — declares `homemodules.<name>.*` options
- `default.nix` — same pattern under `homemodules.*`

When adding a new module, copy from `0_template/` in the matching hierarchy. Modules under `1_deprecated/` are kept for reference only — not imported anywhere.

HM modules are placed in `home-manager.sharedModules` (not `users.<user>.imports`) — this enables proper nixd completions.

### Custom Library (`lib/`)

Always available as `mylib`. Key files:
- `nixos.nix` — host config builders, `mkNixosConfigWithHomeManagerModule`, `mkDarwinConfigWithHomeManagerModule`
- `modules.nix` — `mkBoolOption`, `mkElse`, `attrName`, `attrValue`, `contains`
- `networking.nix` — `mkSystemdNetwork`, `mkStaticSystemdNetwork`
- `ports.nix` — central port table (`mylib.ports.{common,external,hosts,servenix,thinknix,vps,nixinator,nixtop,hostCollisions}`); every service, Caddy vhost, scrape target, and firewall rule references this table instead of literal port numbers
- `containers.nix` — OCI container helpers for services
- `color.nix` — theming helpers (`hexToRGB`, `hexToRGBString`)
- `rofi.nix` — dmenu/walker multi-layer menu script generator

Always use `mylib.<fn>` (available as a special arg) rather than reimplementing these utilities.

### Services

Everything that runs on the servers lives under `system/services/`:

| Path | Content |
|------|---------|
| `system/services/docker/<name>.nix` | OCI container definitions (podman/docker). Each file defines one or more containers. Use the template `system/services/docker/0_TEMPLATE.nix`. |
| `system/services/nixos/<name>/` | Native NixOS service modules (see *Module System*). |

Containers are enabled per host in `system/<hostname>/default.nix`; most run on
`servenix`, a few on `thinknix`. Retired definitions live in
`system/services/docker/1_deprecated/`.

### Secrets

Managed via **sops-nix**. Age keys stored in `flake.nix` under `publicKeys.christoph`. Encrypted `.yaml`/`.json` files live alongside the module that uses them, referenced as `sops.secrets.<name>`.

Secrets are declared **where they are used**, not in a per-host list:

| Consumer | Declaration |
|----------|-------------|
| System module / service (template, env file, `.path`) | `sops.secrets."<name>" = {};` in that module (root-owned, which is enough since activation, systemd and the docker daemon read them as root) |
| Needs a different owner (e.g. `authelia`) | add `owner`/`group`/`mode` to the declaration |
| Home-manager module (the user session reads the file) | `homemodules.sops.secrets = ["<name>"];` — HM modules can't set system options, so `system/systemmodules/sops-nix` folds these in and chowns them to the user |
| Needed before users exist (e.g. `user-password`) | `systemmodules.sops-nix.bootSecrets = ["<name>"];` (sets `neededForUsers`, no owner) |

The WSL hosts (`wslix`, `wslren`) keep `systemmodules.sops-nix.enable = true`
with `useSharedSecrets = false` and `sopsFile = ./secrets.yaml`, declaring their
host-specific secrets (including `user-password` via `bootSecrets`) in
`system/<host>/default.nix`. Both files are encrypted with the same age key
(`~/.secrets/age/age.key` on each machine).

### Impermanence

`systemmodules.impermanence` binds `/persist` into the ephemeral root/home
subvolumes. Only nixinator enables it, but every module declares its own paths
so nothing is lost silently:

| Consumer | Declaration |
|----------|-------------|
| System module / service (`/var/lib/...`, `/etc/...`) | `systemmodules.impermanence.directories = ["/var/lib/docker"];` — bare strings are `0755 root:root`, or use `{ directory = "..."; mode = "u=rwx,g=,o="; }` |
| System module owning something in `$HOME` (e.g. `mime`) | `systemmodules.impermanence.userDirectories = [".local/share/mime"];` |
| Home-manager module | `homemodules.impermanence.directories = [".config/zed"];` — relative to `$HOME`, `0755` and owned by the user |
| App installed by `homemodules/packages` | add the state dirs to its `homemodules.impermanence.directories` list there |
| App installed only on one host (flatpak, Steam, `home/<host>` packages) | `homemodules.impermanence.directories` in `home/<user>/<host>/default.nix` |
| Needed by impermanence/nix/systemd itself | stays in `system/systemmodules/impermanence/default.nix` |

Changing a persisted path is data-loss sensitive: verify with
`nix eval .#nixosConfigurations.nixinator.config.environment.persistence --apply 'p: p."/persist".directories'`
(and `.users.christoph.directories`) that the set is unchanged.

### Reverse proxy (caddy)

`systemmodules.caddy` reverses-proxies the services: thinknix terminates TLS,
servenix is a plain HTTP origin that thinknix forwards to. Services declare their
own vhost instead of the host listing them:

| Consumer | Declaration |
|----------|-------------|
| Service module | `systemmodules.caddy.vhosts.<name> = { port = mylib.ports.servenix.<name>; aliases = ["<name>.vps.chriphost.gay"]; auth = false; };` — served as `<name>.local.chriphost.gay`, with `http://` on the origin host, wildcard TLS on `thinknix`, and optional Authelia `forward_auth` when `auth = true` |
| Host-only names (VPS forwarding list, devices, `:80`/`:9080` catch-alls) | `services.caddy.virtualHosts` in `system/<hostname>/default.nix` |

Public (VPS) names are still listed on thinknix: the services they front are only
imported on servenix, which cannot be seen from there.

Backups follow the same rule: services add their state directories to
`systemmodules.restic.servicePaths` (nixinator sets `includeServicePaths = false`
because it backs up `/persist` as a whole), and their ports to
`systemmodules.network.allowed{TCP,UDP}Ports`.

### Overlays and Custom Derivations

- `overlays/default.nix` — custom derivations + package overrides (`btop` per-core mini-graph patch, `latexminted`, `zathura`)
- `derivations/default.nix` — custom packages: `monolisa`, `qnx-software-center`, `raddbg`, `rcar-xos` (+ versioned attrs), `rcar-xos-fetch`, `rimstack`, `tiddl`, `vscode-remote-server`, `xemu-8bit`
- `derivations/1_deprecated/` — kept for reference, not imported

### Sub-projects

`config/flake.nix` is a separate, reusable development-project template — **not part of the main NixOS flake**. It uses `flake-utils` for multi-system shells.

## Constraints

- No CI, no tests, no linting — this is a configuration repo
- `nix flake check` is the only validation available
- `documentation.enable = false` by default (slow); toggle it if you need man pages
- Hardware config files are auto-generated — never edit them by hand
