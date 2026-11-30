# msr and nin

**msr** searches, extracts, transforms, and replaces text in files or streams. **nin** compares sets of lines or captured keys and can report their distributions.

## Install from this checkout

This branch is a distribution draft. It has no new public release URL. Use the files from the same trusted checkout and verify them against its [SHA-256 manifest](tools/SHA256SUMS). Do not combine a manifest from one revision with binaries from another.

The [MD5 manifest](tools/md5.txt) is retained for compatibility and covers the same release files as the SHA-256 manifest. Installation checks use SHA-256, not MD5.

| Target | Bundled pair |
| --- | --- |
| Windows ARM64 | `msr-arm64.exe`, `nin-arm64.exe` |
| Windows x64 | `msr-x64.exe`, `nin-x64.exe` |
| Windows x86 | `msr-x86.exe`, `nin-x86.exe` |
| Linux ARM64 | `msr-arm64.linux`, `nin-arm64.linux` |
| Linux x64 | `msr-x64.linux`, `nin-x64.linux` |
| Linux x86 | `msr-x86.linux`, `nin-x86.linux` |
| macOS Apple Silicon | `msr-arm64.darwin`, `nin-arm64.darwin` |
| FreeBSD amd64 | `msr-x64.freebsd`, `nin-x64.freebsd` |

- **Apple Silicon:** this exact pair passed native regression testing. There is no Intel or universal macOS build in this draft; use a native ARM64 shell on Apple Silicon.
- **Windows:** the x64 and x86 pairs passed smoke tests on an x64 Windows host (x86 under WOW64). They use the VC runtime and UCRT. The ARM64 pair was checked for checksums and PE architecture, not native execution. These checks do not establish support for older Windows versions.
- **Linux and FreeBSD:** Linux x64 and x86 passed smoke tests under WSL. Native `--version` checks also passed for the exact Linux x64, x86, and ARM64 pairs and the FreeBSD amd64 pair; these are startup checks, not full functional tests or minimum-OS claims. Linux x64 and ARM64 are dynamically linked GNU builds, Linux x86 is static, and FreeBSD amd64 is dynamic.
- **Windows shells:** CMD, PowerShell, Cygwin, and MinGW (including Git Bash) use the same Windows executables for the selected architecture. The bundled x64 and x86 pairs passed `--version` checks in CMD, MinGW, and Cygwin. There is no separate Cygwin download on this branch. When passing Cygwin paths to the native executables, use `cygpath -aw` to convert them to absolute Windows paths.

### POSIX

From the repository root, run `bash check-download-tools.sh`. It prints the two bundled paths, in `msr`, `nin` order, only after both pass SHA-256 verification. It neither downloads nor uses an installed copy. Run those paths directly or install the verified tools in a user-owned directory on `PATH` under the command names `msr` and `nin`. In Cygwin and Git Bash, the paths point to the Windows executables; keep the `.exe` extension when installing.

### Windows

Select **one** architecture from the table. Use PowerShell from the repository root; the example selects ARM64. Both files are checked before either is copied into the user bin directory.

```powershell
$arch = 'arm64'
$manifest = Get-Content -LiteralPath 'tools/SHA256SUMS' -ErrorAction Stop
$pair = 'msr', 'nin'
foreach ($tool in $pair) {
    $name = "$tool-$arch.exe"
    $entries = @($manifest | Where-Object { $_ -cmatch ('^[a-f0-9]{64}  ' + [regex]::Escape($name) + '$') })
    $actual = (Get-FileHash -LiteralPath "tools/$name" -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($entries.Count -ne 1 -or $actual -ne ($entries[0] -split ' ')[0]) {
        throw "Missing or mismatched SHA-256 for $name"
    }
}
$bin = Join-Path $HOME 'bin'
New-Item -ItemType Directory -Force -Path $bin -ErrorAction Stop | Out-Null
foreach ($tool in $pair) {
    $target = Join-Path $bin "$tool.exe"
    $temp = "$target.$([guid]::NewGuid()).tmp"
    try {
        Copy-Item -LiteralPath "tools/$tool-$arch.exe" -Destination $temp -ErrorAction Stop
        if ([IO.File]::Exists($target)) { [IO.File]::Replace($temp, $target, [NullString]::Value) }
        else { [IO.File]::Move($temp, $target) }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}
$env:PATH = "$bin;$env:PATH"
```

The `PATH` change applies to the current shell. Run `msr --version` and `nin --version` to confirm which tools you are using. The tested Windows and Linux x64/x86 pairs in this draft report the build stamp `2026-11-30 12:34:56 +0800`.

## Quick start

Run these examples in a POSIX shell with the verified pair on `PATH`:

```sh
msr --help brief
nin --help brief

printf 'alpha\nbeta\n' | msr --ignore-env=all -x alpha -PAC
printf 'alpha\nalpha\nbeta\n' | nin --ignore-env=all --first stdin --latter nul -u -PAC
```

The search prints `alpha`; deduplication prints `alpha` and `beta` in first-seen order. By default, these examples exit with statuses 1 and 2, respectively: positive statuses can be result counts, not errors. Use the [help and examples guide](usage-by-running/README.md) to find topics for Git search, replacement previews, set comparisons, and machine-readable output. See the [migration notes](tools/readme.txt) before reusing scripts written for the old binaries.

## Run the smoke tests

Run the commands from the repository root. The tests verify the bundled files against SHA-256, ignore user-level tool defaults, and use temporary synthetic input. No installed `msr` or `nin` is required.

```bash
# Linux, Apple Silicon macOS, FreeBSD amd64, Cygwin, or Git Bash
bash tools/linux-test.sh
```

```powershell
# Windows with PowerShell 7 (pwsh on PATH)
.\tools\windows-test.bat
.\tools\test-nin.cmd
# Optionally select the x86 pair on a host that can run it
pwsh -NoProfile -File .\tools\tests\windows-smoke.ps1 -Architecture x86
```

The main tests cover file search (including spaces and parent components in paths), an empty result, replacement preview and write, and `nin` deduplication and directional difference. The Windows suite also parses both tools' JSONL and checks for a complete, error-free final summary. These are smoke tests, not full platform regression or performance results.

### Check a release candidate

Run `python3 tools/tests/distribution-manifest.py` (Python 3.9+) to check the platform map, exact file coverage, and both hashes for every bundled binary. Pass `--tools-dir <STAGED_DIRECTORY>` to check a package before updating the checkout. The MD5 compatibility file must keep its single spaces and CRLF line endings; only SHA-256 is used for installation checks.

#### Git coverage

With Python 3 and Git available, run `python3 tools/tests/repos-regression.py <MSR_BINARY> <EXPECTED_SHA256>` for each target build that claims the Git coverage fix. On Windows, use `py -3` if `python3` is not available. The gate checks the binary's digest before running it and tests mixed targets, valid empty repositories, Git errors, count exits, and candidate listing with `--git-ls-args`.

This is a release gate, separate from the bundled smoke tests. The currently bundled `msr` binaries predate the Git coverage fix and do not pass it: do not use their `scanComplete` value alone to infer that `--repos` covered every target. A pass applies only to the exact binary and environment tested.

## Historical material

The [legacy master README](https://github.com/qualiu/msr/blob/master/README.md) preserves the old download commands and examples. The [archived demos](demo/README.md), [performance reports](perf/README.md), and [help screenshots](usage-by-running/README.md#historical-screenshots) describe earlier binaries. Retired scripts, test inputs, and expected-output logs remain on `master`; use the current smoke tests and built-in help for this draft. External extensions and other repositories may still use the legacy downloads.
