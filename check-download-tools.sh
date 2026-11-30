#!/bin/bash
set -eu

if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    printf 'Usage: %s\nVerify the tools in this checkout and print their paths.\n' "${0##*/}"
    exit 0
fi
if [[ $# != 0 ]]; then
    printf 'Expected no arguments. Use --help for usage.\n' >&2
    exit 2
fi

root=$(cd "$(dirname "$0")" && pwd)
msr_path=$(bash "$root/tools/get-exe-path.sh" msr)
nin_path=$(bash "$root/tools/get-exe-path.sh" nin)
printf '%s\n' "$msr_path" "$nin_path"
