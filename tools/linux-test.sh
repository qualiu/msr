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
trap 'rm -f -- "$fixture/with space.txt" "$fixture/stderr"; rmdir -- "$fixture/child" "$fixture"' EXIT
mkdir -- "$fixture/child"
input="$fixture/with space.txt"
printf 'alpha\nbeta\n' > "$input"
input_arg=$input
parent_arg="$fixture/child/../with space.txt"
case $(uname -s) in
    CYGWIN*)
        input_arg=$(cygpath -aw "$input")
        parent_arg="$(cygpath -aw "$fixture")\child\..\with space.txt" ;;
esac

expect_output() {
    local expected_status=$1 expected=$2 actual status=0
    shift 2
    actual=$("$@" 2> "$fixture/stderr") || status=$?
    if [[ $msr == *.exe ]]; then
        actual=${actual//$'\r\n'/$'\n'}
        actual=${actual%$'\r'}
    fi
    if [[ $status != "$expected_status" || $actual != "$expected" || -s "$fixture/stderr" ]]; then
        printf 'Expected status %s and output [%s]; got status %s and output [%s].\n' \
            "$expected_status" "$expected" "$status" "$actual" >&2
        cat "$fixture/stderr" >&2
        return 1
    fi
}

"$msr" --ignore-env=all --version
"$nin" --ignore-env=all --version
"$msr" --ignore-env=all --help brief > /dev/null
"$nin" --ignore-env=all --help topics > /dev/null

exit_rule=gt0-to-0,le0-to-1
expect_output 0 alpha "$msr" --ignore-env=all -p "$input_arg" -t '^alpha$' -PAC --exit "$exit_rule"
expect_output 0 alpha "$msr" --ignore-env=all -p "$parent_arg" -t '^alpha$' -PAC --exit "$exit_rule"
expect_output 1 '' "$msr" --ignore-env=all -p "$input_arg" -t '^missing$' -PAC --exit "$exit_rule"
expect_output 0 gamma "$msr" --ignore-env=all -p "$input_arg" -t '^alpha$' -o gamma -PAC --exit "$exit_rule"
expect_output 0 $'alpha\nbeta' cat "$input"
expect_output 0 '' "$msr" --ignore-env=all -p "$input_arg" -t '^alpha$' -o gamma -R -PAC --exit "$exit_rule"
expect_output 0 $'gamma\nbeta' cat "$input"
printf 'alpha\nalpha\nbeta\n' | expect_output 0 $'alpha\nbeta' \
    "$nin" --ignore-env=all --first stdin --latter nul -u -PAC --exit "$exit_rule"
printf 'alpha\nalpha\nbeta\n' | expect_output 0 alpha \
    "$nin" --ignore-env=all --first stdin --latter "$input_arg" -u -Z -PAC --exit "$exit_rule"
printf 'gamma\nbeta\n' | expect_output 1 '' \
    "$nin" --ignore-env=all --first stdin --latter "$input_arg" -u -Z -PAC --exit "$exit_rule"
printf 'id=alpha:first\nid=beta:first\nid=alpha:duplicate\n' | expect_output 0 $'alpha\nbeta' \
    "$nin" --ignore-env=all --first stdin --latter nul --regex-first '^id=([a-z]+):' -u -PAC --exit "$exit_rule"

printf 'Bundled msr and nin smoke tests passed.\n'
