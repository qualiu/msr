#!/bin/bash
set -eu

case ${1:-} in
    ''|-h|--help)
        printf 'Usage: %s TOOL [SHOW_PATH] [NO_CHMOD]\n' "${0##*/}"
        printf 'Verify and print the bundled path for msr or nin.\n'
        exit 0 ;;
    msr|nin) tool=$1 ;;
    *) printf 'Expected msr or nin, got: %s\n' "$1" >&2; exit 2 ;;
esac

tool_dir=$(cd "$(dirname "$0")" && pwd)
system=$(uname -s)
arch=$(uname -m)
case $system in
    MINGW*|MSYS*)
        system=Windows
        arch=${PROCESSOR_ARCHITEW6432:-${PROCESSOR_ARCHITECTURE:-$arch}} ;;
    CYGWIN*)
        printf 'This draft has no verified Cygwin pair. Use the legacy master distribution.\n' >&2
        exit 1 ;;
esac
case $arch in
    aarch64|arm64|ARM64) arch=arm64 ;;
    amd64|AMD64|x86_64) arch=x64 ;;
    i[3-6]86|x86) arch=x86 ;;
esac

suffix=$(awk -v target_os="$system" -v target_arch="$arch" '
    $1 == target_os && $2 == target_arch { print $3; matches++ }
    END { if (matches != 1) exit 1 }
' "$tool_dir/release-platforms.tsv") || {
    printf 'No bundled binary for %s/%s.\n' "$system" "$arch" >&2
    exit 1
}
name=$tool$suffix
path=$tool_dir/$name
if [[ ! -f $path || -L $path ]]; then
    printf 'Bundled binary is missing or not a regular file: %s\n' "$path" >&2
    exit 1
fi
expected=$(awk -v name="$name" '
    $2 == name { print $1; matches++ }
    END { if (matches != 1) exit 1 }
' "$tool_dir/SHA256SUMS") || {
    printf 'Expected exactly one SHA-256 entry for %s.\n' "$name" >&2
    exit 1
}

if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum < "$path")
elif command -v shasum >/dev/null 2>&1; then
    actual=$(shasum -a 256 < "$path")
elif command -v sha256 >/dev/null 2>&1; then
    actual=$(sha256 -q < "$path")
else
    printf 'No SHA-256 utility found.\n' >&2
    exit 1
fi
if [[ ${actual%% *} != "$expected" ]]; then
    printf 'SHA-256 mismatch: %s\n' "$path" >&2
    exit 1
fi
if [[ $system != Windows && ! -x $path && ${3:-0} != 1 ]]; then
    printf 'Bundled binary is not executable: %s\n' "$path" >&2
    exit 1
fi
if [[ ${2:-0} == 1 ]]; then
    printf 'Verified %s at %s\n' "$tool" "$path" >&2
fi
printf '%s\n' "$path"
