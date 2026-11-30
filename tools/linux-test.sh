#!/bin/bash
set -euo pipefail

if [[ $# != 0 ]]; then
    printf 'Usage: %s\nRun a self-contained smoke test with the verified bundled pair.\n' "${0##*/}" >&2
    exit 2
fi

tool_dir=$(cd "$(dirname "$0")" && pwd)
msr=$(bash "$tool_dir/get-exe-path.sh" msr)
nin=$(bash "$tool_dir/get-exe-path.sh" nin)
fixture=$(mktemp -d "${TMPDIR:-/tmp}/msr-smoke.XXXXXX")
trap 'rm -f -- "$fixture/with space.txt" "$fixture/stderr"; rmdir -- "$fixture"' EXIT
input="$fixture/with space.txt"
printf 'alpha\nbeta\n' > "$input"

expect_output() {
    local expected=$1 actual
    shift
    actual=$("$@" 2> "$fixture/stderr") || {
        cat "$fixture/stderr" >&2
        return 1
    }
    if [[ $actual != "$expected" || -s "$fixture/stderr" ]]; then
        printf 'Expected [%s], got [%s].\n' "$expected" "$actual" >&2
        cat "$fixture/stderr" >&2
        return 1
    fi
}

"$msr" --ignore-env=all --version
"$nin" --ignore-env=all --version
"$msr" --ignore-env=all --help brief > /dev/null
"$nin" --ignore-env=all --help topics > /dev/null

exit_rule=gt0-to-0,le0-to-1
expect_output alpha "$msr" --ignore-env=all -p "$input" -t '^alpha$' -PAC --exit "$exit_rule"
expect_output gamma "$msr" --ignore-env=all -p "$input" -t '^alpha$' -o gamma -PAC --exit "$exit_rule"
expect_output alpha "$msr" --ignore-env=all -p "$input" -t '^alpha$' -PAC --exit "$exit_rule"
expect_output '' "$msr" --ignore-env=all -p "$input" -t '^alpha$' -o gamma -R -PAC --exit "$exit_rule"
expect_output gamma "$msr" --ignore-env=all -p "$input" -t '^gamma$' -PAC --exit "$exit_rule"
printf 'alpha\nalpha\nbeta\n' | expect_output $'alpha\nbeta' "$nin" --ignore-env=all --first stdin --latter nul -u -PAC --exit "$exit_rule"

printf 'Bundled msr and nin smoke tests passed.\n'
