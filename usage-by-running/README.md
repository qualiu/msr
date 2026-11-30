# Help and examples

Use the help from the binary you run. Start with `msr --help brief` or
`nin --help brief`; use `--help topics` for the topic list, `-h` for the full
option reference, or `--help all` for both. Separate topic names with commas,
for example `msr --help git,files`.

| Task | Where to start |
| --- | --- |
| Search text, use regexes, or load a pattern file | `msr --help search,regex,patterns` |
| Select Git candidates, consume path lists, or inventory directories | `msr --help git,files,dirs` |
| Examine logs or blocks, or preview a replacement | `msr --help logs,time,blocks,file-edit` |
| Extract or rewrite text without writing files, or aggregate numbers | `msr --help transform,stats` |
| Compare sets or keep the first record per key | `nin --help compare,dedup,project` |
| Count frequencies or build a Pareto report | `nin --help distribution` |
| Check streams, structured results, and exit status | `msr --help output,reports,jsonl,exit` or `nin --help output,reports,jsonl,exit` |
| Diagnose environment, quoting, limits, and unexpected results | `--help debug,env,shells,limits,pitfalls` on either tool |

Both tools have `--help recipes` for more examples. For compatibility with
older scripts, see the [migration notes](../tools/readme.txt).

## Search and preview

From the root of this Git checkout, search the tracked README. `--git-ls-args`
passes the Git selection and pathspec; `-I` routes the report to stderr.

```sh
msr --ignore-env=all --repos . --git-ls-args '--no-others -- README.md' -x 'Quick start' -IC
```

When Git itself selects the input files, use a NUL-delimited path list to
preserve whitespace and embedded newlines in UTF-8 filenames. Check Git's
status before searching; `msr`'s status cannot tell you if Git failed.

```sh
paths=$(mktemp) &&
  git ls-files -z --cached -- README.md > "$paths" &&
  msr --ignore-env=all -w "$paths" --path-list-format nul -x 'Quick start' -IC
```

This example runs from the checkout root. Remove the temporary path list when
you are done. See `msr --help git,files` for more selection and framing options.

Given a `settings.txt` containing `name=draft`, preview the replacement. The
input stays unchanged: `-j` shows replacement evidence; `-R` would write.
Review the evidence before adding `-R` (add `-K` with `-R` to keep a backup).

```sh
msr --ignore-env=all -p settings.txt -t '^name=draft$' -o 'name=ready' -j -C
```

## Compare and project

This comparison prints keys in `current.txt` that are absent from
`baseline.txt`. Swap the inputs for removals, or add `-m` for their
intersection. For a file ending in LF, `-Z` drops the synthetic trailing empty
row. Stdin does not add that row; there `-Z` can drop a real trailing blank.

```sh
nin --ignore-env=all --first current.txt --latter baseline.txt -Z -PAC
```

Capture group 1 defines the key. With `-u -w`, the output keeps the first
original record for each key (`id=alpha:first` and `id=beta:first` here).

```sh
printf 'id=alpha:first\nid=beta:first\nid=alpha:duplicate\n' |
  nin --ignore-env=all --first stdin --latter nul --regex-first '^id=([^:]+):' -u -w -PAC
```

## Read machine output

The POSIX examples emit `msr.search.v1` and `nin.set.v1` JSONL, respectively.
Require a final `summary` event with `scanComplete: true` and
`hadErrors: false` before trusting the scan totals. A missing summary is not
an empty result. If you need every result row, also check `hiddenRows: 0`:
display limits such as `-H 1` can hide results without making the scan
incomplete. Do not parse human-readable reports or rely on exit status alone.
The bundled `msr` has a separate [Git coverage limitation](../README.md#git-coverage).

```sh
printf 'alpha\nbeta\n' | msr --ignore-env=all -t '^alpha$' --output-format jsonl -C
printf 'alpha\nalpha\nbeta\n' |
  nin --ignore-env=all --first stdin --latter nul -u --output-format jsonl -C
```

## Historical screenshots

These snapshots are for earlier builds, not the current option reference or
platform support matrix.

- msr:
  - [msr-Windows.html](https://qualiu.github.io/msr/usage-by-running/msr-Windows.html)
  - [msr-CentOS-7.html](https://qualiu.github.io/msr/usage-by-running/msr-CentOS-7.html)
  - [msr-Darwin-Arm64.html](https://qualiu.github.io/msr/usage-by-running/msr-Darwin-Arm64.html)
  - [msr-Cygwin.html](https://qualiu.github.io/msr/usage-by-running/msr-Cygwin.html)
  - [msr-Fedora-25.html](https://qualiu.github.io/msr/usage-by-running/msr-Fedora-25.html)
  - [msr-i386-CentOS-32bit.html](https://qualiu.github.io/msr/usage-by-running/msr-i386-CentOS-32bit.html)

- nin:
  - [nin-Windows.html](https://qualiu.github.io/msr/usage-by-running/nin-Windows.html)
  - [nin-CentOS-7.html](https://qualiu.github.io/msr/usage-by-running/nin-CentOS-7.html)
  - [nin-Darwin-Arm64.html](https://qualiu.github.io/msr/usage-by-running/nin-Darwin-Arm64.html)
  - [nin-Cygwin.html](https://qualiu.github.io/msr/usage-by-running/nin-Cygwin.html)
  - [nin-Fedora-25.html](https://qualiu.github.io/msr/usage-by-running/nin-Fedora-25.html)
  - [nin-i386-CentOS-32bit.html](https://qualiu.github.io/msr/usage-by-running/nin-i386-CentOS-32bit.html)
  
