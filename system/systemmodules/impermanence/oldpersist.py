#!/usr/bin/env python3
"""List (and optionally prune) paths under /persist not declared by impermanence."""

import argparse
import json
import os
import shlex
import shutil
import stat
import subprocess
import sys
from pathlib import Path


def norm_rel(path: str, persist_root: str) -> str:
    root = os.path.normpath(persist_root).rstrip("/")
    p = os.path.normpath(path)
    if p == root:
        return ""
    if p.startswith(root + "/"):
        p = p[len(root) + 1 :]
    return p.lstrip("/")


def build_sets(declared_raw: list[str], persist_root: str) -> tuple[set[str], set[str]]:
    declared: set[str] = set()
    ancestors: set[str] = set()
    for raw in declared_raw:
        rel = norm_rel(raw, persist_root)
        if not rel:
            continue
        declared.add(rel)
        parts = rel.split("/")
        for i in range(1, len(parts)):
            ancestors.add("/".join(parts[:i]))
    return declared, ancestors


def entry_kind(entry: os.DirEntry[str]) -> str:
    if entry.is_symlink():
        return "link"
    if entry.is_dir(follow_symlinks=False):
        return "dir"
    if entry.is_file(follow_symlinks=False):
        return "file"
    return "other"


def disk_usage_bytes(path: str, root_dev: int) -> int:
    seen_inodes: set[tuple[int, int]] = set()
    total = 0

    def add_stat(st: os.stat_result) -> None:
        nonlocal total
        if st.st_nlink > 1:
            key = (st.st_dev, st.st_ino)
            if key in seen_inodes:
                return
            seen_inodes.add(key)
        total += st.st_blocks * 512

    try:
        st = os.lstat(path)
    except OSError:
        return 0

    add_stat(st)
    if not stat.S_ISDIR(st.st_mode) or st.st_dev != root_dev:
        return total

    stack = [path]
    while stack:
        cur = stack.pop()
        try:
            with os.scandir(cur) as it:
                for entry in it:
                    try:
                        est = entry.stat(follow_symlinks=False)
                    except OSError:
                        continue
                    if est.st_dev != root_dev:
                        continue
                    add_stat(est)
                    if stat.S_ISDIR(est.st_mode):
                        stack.append(entry.path)
        except OSError:
            continue
    return total


def format_size(num_bytes: int) -> str:
    size = float(num_bytes)
    for unit in ("B", "KiB", "MiB", "GiB", "TiB"):
        if size < 1024.0 or unit == "TiB":
            if unit == "B":
                return f"{int(size):>6} B  "
            return f"{size:>6.1f} {unit:<3}"
        size /= 1024.0
    return f"{size:>6.1f} TiB"


def find_stale(
    persist_root: str, declared: set[str], ancestors: set[str]
) -> list[tuple[int, str, str]]:
    root_dev = os.lstat(persist_root).st_dev
    stale: list[tuple[int, str, str]] = []

    def walk(abs_dir: str, rel_dir: str) -> None:
        try:
            entries = list(os.scandir(abs_dir))
        except OSError as err:
            print(f"warning: cannot read {abs_dir}: {err}", file=sys.stderr)
            return

        for entry in entries:
            rel = entry.name if not rel_dir else f"{rel_dir}/{entry.name}"
            if rel in declared:
                continue
            if rel in ancestors and entry.is_dir(follow_symlinks=False):
                walk(entry.path, rel)
                continue
            kind = entry_kind(entry)
            size = disk_usage_bytes(entry.path, root_dev)
            stale.append((size, kind, entry.path))

    walk(persist_root, "")
    return stale


def run_interactive(
    items: list[tuple[int, str, str]],
    fzf_bin: str,
    eza_bin: str,
    bat_bin: str,
    self_cmd: list[str],
) -> int:
    lines = [f"{format_size(sz)}  [{kind:<4}]  {path}" for sz, kind, path in items]
    preview_cmd = (
        'p=$(printf "%s" {} | sed "s/^.*\\]  //"); '
        'if [ -L "$p" ]; then ls -la "$p"; '
        f'elif [ -d "$p" ]; then {eza_bin} -la --color=always --icons=always "$p"; '
        f'else {bat_bin} --color=always --style=numbers --line-range=:100 "$p"; fi'
    )
    delete_cmd = (
        'p=$(printf "%s" {} | sed "s/^.*\\]  //"); '
        'printf "\\nDelete %s permanently? [y/N] " "$p"; '
        'read -r ans; '
        'if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then rm -rf -- "$p"; fi'
    )
    reload_cmd = shlex.join(self_cmd + ["--plain"])
    proc = subprocess.run(
        [
            fzf_bin,
            "--ansi",
            "--header",
            "ENTER: print path | CTRL-D: delete (with confirm) | CTRL-R: reload",
            "--preview",
            preview_cmd,
            "--bind",
            f"ctrl-d:execute({delete_cmd})+reload({reload_cmd})",
            "--bind",
            f"ctrl-r:reload({reload_cmd})",
        ],
        input="\n".join(lines),
        text=True,
        stdout=subprocess.PIPE,
    )
    if proc.returncode == 0 and proc.stdout.strip():
        for line in proc.stdout.strip().splitlines():
            path = line.split("]  ", 1)[-1]
            print(path)
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Find stale paths under /persist not declared by impermanence."
    )
    parser.add_argument(
        "--persist-root",
        default="/persist",
        help=argparse.SUPPRESS,
    )
    parser.add_argument(
        "--declared-json",
        required=True,
        help=argparse.SUPPRESS,
    )
    parser.add_argument("--fzf", default="fzf", help=argparse.SUPPRESS)
    parser.add_argument("--eza", default="eza", help=argparse.SUPPRESS)
    parser.add_argument("--bat", default="bat", help=argparse.SUPPRESS)
    parser.add_argument(
        "-i",
        "--interactive",
        action="store_true",
        help="Browse stale paths in fzf (with preview and confirmed delete).",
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
        "--plain",
        action="store_true",
        help=argparse.SUPPRESS,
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

    if not args.declared_json or not Path(args.declared_json).is_file():
        print("error: declared paths file not found", file=sys.stderr)
        return 1

    if not Path(args.persist_root).is_dir():
        print(f"error: persist root {args.persist_root} does not exist", file=sys.stderr)
        return 1

    declared_raw = json.loads(Path(args.declared_json).read_text())
    declared, ancestors = build_sets(declared_raw, args.persist_root)
    stale = find_stale(args.persist_root, declared, ancestors)

    if args.by_name:
        stale.sort(key=lambda item: item[2])
    else:
        stale.sort(key=lambda item: (-item[0], item[2]))

    if args.interactive:
        if not stale:
            print(f"No stale paths found in {args.persist_root}.")
            return 0
        self_cmd = [
            sys.executable,
            sys.argv[0],
            "--no-sudo",
            "--persist-root",
            args.persist_root,
            "--declared-json",
            args.declared_json,
        ]
        if args.by_name:
            self_cmd.append("--by-name")
        return run_interactive(stale, args.fzf, args.eza, args.bat, self_cmd)

    if args.paths:
        for _, _, path in stale:
            print(path)
        return 0

    if args.plain:
        for sz, kind, path in stale:
            print(f"{format_size(sz)}  [{kind:<4}]  {path}")
        return 0

    if not stale:
        print(f"No stale paths found in {args.persist_root}.")
        return 0

    total_bytes = sum(sz for sz, _, _ in stale)
    for sz, kind, path in stale:
        print(f"{format_size(sz)}  [{kind:<4}]  {path}")
    print(f"\n{len(stale)} stale path(s), {format_size(total_bytes).strip()} total.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
