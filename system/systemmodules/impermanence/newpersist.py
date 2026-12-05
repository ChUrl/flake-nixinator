#!/usr/bin/env python3
"""List ephemeral directories/files on / and $HOME not yet persisted."""

import argparse
import fnmatch
import json
import os
import shutil
import stat
import sys
from pathlib import Path


# Standard NixOS ephemeral paths that are recreated or intentionally transient.
# Skipped by default; pass --all to include them.
DEFAULT_ROOT_IGNORES = {
    "bin",
    "dev",
    "etc/NIXOS",
    "etc/group",
    "etc/gshadow",
    "etc/hostname",
    "etc/hosts",
    "etc/mtab",
    "etc/passwd",
    "etc/profiles",
    "etc/resolv.conf",
    "etc/shadow",
    "etc/static",
    "etc/subgid",
    "etc/subuid",
    "lib",
    "lib64",
    "lost+found",
    "proc",
    "run",
    "sbin",
    "sys",
    "tmp",
    "usr",
    "var/cache",
    "var/empty",
    "var/lock",
    "var/log",
    "var/run",
    "var/tmp",
}

MANAGED_SYMLINK_PREFIXES = (
    "/nix/store/",
    "/etc/static/",
    "/etc/profiles/",
    "/run/",
)


def norm_abs(path: str) -> str:
    p = os.path.normpath(path)
    if p != "/":
        p = p.rstrip("/")
    return p


def load_ignore_patterns(path: Path) -> list[str]:
    if not path.is_file():
        return []
    patterns: list[str] = []
    for raw in path.read_text(errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or line.startswith("!"):
            continue
        patterns.append(line.strip("/"))
    return patterns


def matches_ignore(rel: str, name: str, patterns: list[str]) -> bool:
    for pat in patterns:
        if "/" in pat:
            if rel == pat or rel.startswith(pat + "/") or fnmatch.fnmatch(rel, pat):
                return True
        else:
            if name == pat or fnmatch.fnmatch(name, pat):
                return True
    return False


def is_managed_symlink(path: str, home_dir: str) -> bool:
    try:
        target = os.readlink(path)
    except OSError:
        return False
    if not os.path.isabs(target):
        target = os.path.normpath(os.path.join(os.path.dirname(path), target))
    if target.startswith(MANAGED_SYMLINK_PREFIXES):
        return True
    # Symlinks pointing into persisted directories (e.g. ~/.nextcloud/*)
    nextcloud = os.path.join(home_dir, ".nextcloud")
    if target == nextcloud or target.startswith(nextcloud + "/"):
        return True
    return False


def format_size(num_bytes: int) -> str:
    size = float(num_bytes)
    for unit in ("B", "KiB", "MiB", "GiB", "TiB"):
        if size < 1024.0 or unit == "TiB":
            if unit == "B":
                return f"{int(size):>6} B  "
            return f"{size:>6.1f} {unit:<3}"
        size /= 1024.0
    return f"{size:>6.1f} TiB"


def scan_root(
    scan_dir: str,
    declared_abs: set[str],
    ancestors_abs: set[str],
    ignore_patterns: list[str],
    default_ignores: set[str],
    home_dir: str,
    include_all: bool,
) -> list[tuple[int, str, str]]:
    scan_dir = norm_abs(scan_dir)
    if not os.path.isdir(scan_dir):
        return []

    root_st = os.lstat(scan_dir)
    root_dev = root_st.st_dev
    seen_inodes: set[tuple[int, int]] = set()
    results: list[tuple[int, str, str]] = []

    def entry_bytes(st: os.stat_result) -> int:
        if st.st_nlink > 1:
            key = (st.st_dev, st.st_ino)
            if key in seen_inodes:
                return 0
            seen_inodes.add(key)
        return st.st_blocks * 512

    def rel_from_scan(abs_path: str) -> str:
        if scan_dir == "/":
            return abs_path.lstrip("/")
        return abs_path[len(scan_dir) + 1 :]

    # Returns (state, total_bytes, has_real_content)
    # state in {"managed", "pure_new", "mixed"}
    def walk(abs_dir: str, is_root: bool) -> tuple[str, int, bool]:
        try:
            entries = list(os.scandir(abs_dir))
        except OSError as err:
            print(f"warning: cannot read {abs_dir}: {err}", file=sys.stderr)
            return ("managed", 0, False)

        has_managed_child = is_root or (abs_dir in ancestors_abs)
        pure_children: list[tuple[int, str, str]] = []
        total_new_bytes = 0
        has_real_content = False

        for entry in entries:
            abs_path = norm_abs(entry.path)
            rel = rel_from_scan(abs_path)

            if abs_path in declared_abs:
                has_managed_child = True
                continue

            if not include_all:
                if rel in default_ignores or matches_ignore(rel, entry.name, ignore_patterns):
                    has_managed_child = True
                    continue

            try:
                st = entry.stat(follow_symlinks=False)
            except OSError:
                continue

            # Different filesystem = mountpoint (e.g. /persist bind mount, /nix, /proc, /home)
            if st.st_dev != root_dev:
                has_managed_child = True
                continue

            if stat.S_ISLNK(st.st_mode):
                if is_managed_symlink(abs_path, home_dir):
                    has_managed_child = True
                    continue
                sz = entry_bytes(st)
                total_new_bytes += sz
                has_real_content = True
                pure_children.append((sz, "link", abs_path))
                continue

            if stat.S_ISDIR(st.st_mode):
                child_state, child_bytes, child_real = walk(abs_path, is_root=False)
                if child_state == "managed":
                    has_managed_child = True
                elif child_state == "mixed":
                    has_managed_child = True
                elif child_state == "pure_new":
                    if child_real:
                        sz = child_bytes + entry_bytes(st)
                        total_new_bytes += sz
                        has_real_content = True
                        pure_children.append((sz, "dir", abs_path))
                    else:
                        # Empty directory: only noise if inside a mixed container
                        has_managed_child = True
                continue

            # Regular file (or fifo/socket/etc.)
            sz = entry_bytes(st)
            total_new_bytes += sz
            has_real_content = True
            kind = "file" if stat.S_ISREG(st.st_mode) else "other"
            pure_children.append((sz, kind, abs_path))

        if has_managed_child:
            results.extend(pure_children)
            return ("mixed" if (pure_children or not is_root) else "managed", 0, False)

        if not has_real_content:
            return ("managed", 0, False)

        return ("pure_new", total_new_bytes, True)

    walk(scan_dir, is_root=True)
    return results


def main() -> int:
    parser = argparse.ArgumentParser(
        description="List ephemeral directories/files on / and $HOME not yet persisted."
    )
    parser.add_argument(
        "--home-dir",
        required=True,
        help=argparse.SUPPRESS,
    )
    parser.add_argument(
        "--declared-json",
        required=True,
        help=argparse.SUPPRESS,
    )
    parser.add_argument(
        "--root-dir",
        default="/",
        help=argparse.SUPPRESS,
    )
    parser.add_argument(
        "-s",
        "--scope",
        choices=("all", "root", "home"),
        default="all",
        help="Which ephemeral subvolume(s) to scan (default: all).",
    )
    parser.add_argument(
        "-a",
        "--all",
        action="store_true",
        help="Ignore built-in OS skip list and fdignore files.",
    )
    parser.add_argument(
        "-d",
        "--dirs-only",
        action="store_true",
        help="Show only directories (skip loose top-level files).",
    )
    parser.add_argument(
        "-n",
        "--by-name",
        action="store_true",
        help="Sort alphabetically by path instead of largest first.",
    )
    parser.add_argument(
        "-p",
        "--paths",
        action="store_true",
        help="Print only raw paths (one per line, for scripting).",
    )
    parser.add_argument(
        "--no-sudo",
        action="store_true",
        help="Do not automatically elevate with sudo.",
    )
    args = parser.parse_args()

    if os.geteuid() != 0 and not args.no_sudo:
        sudo = shutil.which("sudo")
        if sudo:
            os.execv(sudo, [sudo, sys.executable, *sys.argv])

    if not Path(args.declared_json).is_file():
        print("error: declared paths file not found", file=sys.stderr)
        return 1

    declared_raw = json.loads(Path(args.declared_json).read_text())
    declared_abs: set[str] = set()
    ancestors_abs: set[str] = set()
    for raw in declared_raw:
        p = norm_abs(raw)
        declared_abs.add(p)
        parent = os.path.dirname(p)
        while parent and parent != "/":
            ancestors_abs.add(parent)
            parent = os.path.dirname(parent)

    home_dir = norm_abs(args.home_dir)
    ignore_dir = Path(home_dir) / ".config" / "impermanence"
    root_patterns = load_ignore_patterns(ignore_dir / "fdignore-root")
    home_patterns = load_ignore_patterns(ignore_dir / "fdignore-home")

    items: list[tuple[int, str, str]] = []
    if args.scope in ("all", "root"):
        items.extend(
            scan_root(
                args.root_dir,
                declared_abs | {home_dir},
                ancestors_abs,
                root_patterns,
                DEFAULT_ROOT_IGNORES,
                home_dir,
                args.all,
            )
        )
    if args.scope in ("all", "home"):
        items.extend(
            scan_root(
                home_dir,
                declared_abs,
                ancestors_abs,
                home_patterns,
                set(),
                home_dir,
                args.all,
            )
        )

    if args.dirs_only:
        items = [it for it in items if it[1] == "dir"]

    if args.by_name:
        items.sort(key=lambda item: item[2])
    else:
        items.sort(key=lambda item: (-item[0], item[2]))

    if args.paths:
        for _, _, path in items:
            print(path)
        return 0

    if not items:
        print("No unpersisted paths found.")
        return 0

    total_bytes = sum(sz for sz, _, _ in items)
    for sz, kind, path in items:
        print(f"{format_size(sz)}  [{kind:<4}]  {path}")
    print(f"\n{len(items)} unpersisted path(s), {format_size(total_bytes).strip()} total.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
