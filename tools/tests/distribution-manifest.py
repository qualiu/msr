#!/usr/bin/env python3
"""Verify the platform map, both manifests, and all bundled binaries."""

import argparse
import hashlib
from pathlib import Path
import re


def platforms(directory):
    keys, suffixes = set(), set()
    extensions = {"Darwin": "darwin", "FreeBSD": "freebsd", "Linux": "linux", "Windows": "exe"}
    for row in (directory / "release-platforms.tsv").read_text(encoding="ascii").splitlines():
        system, arch, suffix = row.split("\t")
        if (system not in extensions or arch not in {"arm64", "x64", "x86"}
                or suffix != f"-{arch}.{extensions[system]}" or (system, arch) in keys):
            raise ValueError(f"Invalid or duplicate platform: {row!r}")
        keys.add((system, arch))
        suffixes.add(suffix)
    if not keys:
        raise ValueError("Platform map is empty.")
    return {f"{tool}{suffix}" for suffix in suffixes for tool in ("msr", "nin")}


def manifest(directory, filename, width, spaces, newline, expected):
    raw = (directory / filename).read_bytes()
    if newline == b"\n":
        raw = raw.replace(b"\r\n", b"\n")
    if not raw.endswith(newline):
        raise ValueError(f"Missing required final line ending in {filename}.")
    pattern = re.compile(rb"([0-9a-f]{%d})%s(\S+)" % (width, spaces))
    entries = {}
    for number, row in enumerate(raw[:-len(newline)].split(newline), 1):
        match = pattern.fullmatch(row)
        if not match:
            raise ValueError(f"Invalid format in {filename}, row {number}.")
        digest, raw_name = match.groups()
        name = raw_name.decode("ascii")
        if name in entries or name not in expected:
            raise ValueError(f"Unexpected or duplicate entry in {filename}: {name}")
        entries[name] = digest.decode("ascii")
    if expected != entries.keys():
        raise ValueError(f"Missing from {filename}: {', '.join(sorted(expected - entries.keys()))}")
    return entries


def verify(directory):
    expected = platforms(directory)
    actual = {entry.name for entry in directory.iterdir()
              if re.match(r"(?:msr|nin)(?:$|[.-])", entry.name)}
    if actual != expected:
        raise ValueError(f"Bundled files differ from platform map; missing={sorted(expected - actual)}, "
                         f"unexpected={sorted(actual - expected)}")
    sha256 = manifest(directory, "SHA256SUMS", 64, b"  ", b"\n", expected)
    md5 = manifest(directory, "md5.txt", 32, b" ", b"\r\n", expected)
    for name in sorted(expected):
        binary = directory / name
        if not binary.is_file() or binary.is_symlink():
            raise ValueError(f"Not a regular bundled file: {name}")
        data = binary.read_bytes()
        if hashlib.sha256(data).hexdigest() != sha256[name]:
            raise ValueError(f"SHA-256 mismatch: {name}")
        if hashlib.md5(data, usedforsecurity=False).hexdigest() != md5[name]:
            raise ValueError(f"MD5 mismatch: {name}")
    return len(expected)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tools-dir", type=Path, default=Path(__file__).resolve().parents[1],
                        help="Check a staged tools directory instead of this checkout.")
    args = parser.parse_args()
    try:
        count = verify(args.tools_dir)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Distribution check failed: {error}\n")
    print(f"Verified both manifests for {count} binaries.")


if __name__ == "__main__":
    main()
