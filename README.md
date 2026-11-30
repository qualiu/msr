# msr and nin

**msr** searches, extracts, transforms, and replaces text in files or streams. **nin** compares sets of lines or captured keys and can report their distributions.

## Install from this checkout

This branch is a distribution draft. It has no new public release URL. Use the files from the same trusted checkout and verify them against its [SHA-256 manifest](tools/SHA256SUMS). Do not combine a manifest from one revision with binaries from another.

The [MD5 manifest](tools/md5.txt) is retained for compatibility and also lists the legacy Cygwin binaries. Installation checks use SHA-256, not MD5.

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
- **Windows:** the ARM64 files are native ARM64 PE binaries. Their checksums and architecture were verified; native execution is not yet attested here. A Win32 binary is not proof of support for older Windows. The x64 and x86 pairs use the VC runtime and UCRT.
- **Linux and FreeBSD:** Linux x64 and ARM64 are dynamically linked GNU builds, Linux x86 is static, and FreeBSD amd64 is dynamic. Binary presence does not establish a minimum supported OS. Start Linux ARM64 validation on Ubuntu 24.04.
- **Cygwin:** the standalone legacy files are retained for now but are not part of this verified batch. The current Windows x64 pair still needs a Cygwin path, pipe, and quoting test before replacing them.

### POSIX

From the repository root, run `bash check-download-tools.sh`. It prints the two bundled paths, in `msr`, `nin` order, only after both pass SHA-256 verification. It neither downloads nor uses an installed copy. Run those paths directly or install the verified files under the names `msr` and `nin` in a user-owned directory on `PATH`.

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

The `PATH` change applies to the current shell. Run `msr --version` and `nin --version` to confirm which tools you are using.

## Quick start

```sh
msr --help brief
nin --help brief
msr -rp ./notes -f '\.txt$' -x 'release' -C
msr -p ./notes/sample.txt -t 'draft' -o 'ready' -j -C
printf 'alpha\nalpha\nbeta\n' | nin --first stdin --latter nul -u -PAC
```

The replace example is a preview; inspect it before using `-R` to write. Use `--help topics` to find the runtime documentation and see the [migration notes](tools/readme.txt) for script compatibility.

## Historical material

The [legacy master README](https://github.com/qualiu/msr/blob/master/README.md) preserves the old download commands, screenshots, and examples. The [historical performance reports](perf/README.md) and [usage screenshots](usage-by-running/README.md) do not characterize the new binaries. External extensions and other repositories may still use the legacy downloads.
