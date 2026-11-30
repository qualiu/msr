msr and nin migration notes
===========================

See the root README for installation and the help and examples guide. The
running binaries provide their own option reference: use --help brief,
--help topics, or --help TOPIC.

msr
---
- Give -r an explicit input source, such as -rp ./notes. Document paths with
  --paths or -p; --path is a compatibility spelling.
- Use --help patterns for UTF-8 pattern files and the any, all-row, and
  all-file modes. Specify --pattern-syntax regex or literal with --pattern-file.
- Empty patterns and the bare -t . and --nt . probes are rejected. Use ^. when
  you mean a nonempty line. Negative line numbers, bad ranges, and a zero
  divisor in --exit are rejected. Use --help exit for return-value rules.
- Preview replacements with -o and -j before adding -R. Add -K with -R for
  backups; --force does not permit writes after encoding repair or detection.
- Use --help dirs for directory inventory. Logical byte totals do not estimate
  reclaimable space.
- Time-window filtering uses nanosecond precision; check old boundary tests
  against the new semantics before adopting them.

nin
---
- Prefer named sources, for example --first stdin --latter nul. A bare -- does
  not act as a general end-of-options marker. Use NIN_DEFAULT_ARGS for output
  defaults, or --ignore-env=all when reproducibility matters.
- FIRST minus LATTER is directional. Use -m for intersection; use -Z for
  newline-terminated files when a final empty row is not a key. With
  --regex-first or --regex-latter, group 1 supplies the comparison key.

Scripts and tests
-----------------
- A positive status can be a result count, and POSIX truncates that count to
  eight bits. For automation, use deliberate --exit rules and check stderr.
  The smoke tests use --exit gt0-to-0,le0-to-1 to map positive counts to 0
  and nonpositive values to 1. This mapping alone cannot distinguish an
  empty result from an error. Check stderr and the final report where present.
- For structured output, use --output-format jsonl and --help jsonl. Read the
  final summary for completeness (scanComplete and hadErrors) and counts;
  do not parse human-readable summaries. Do not mix JSONL with -A or -I.
- Plain --repos -l lists Git candidates. --git-ls-args narrows the Git
  selection, not the current filesystem state. A tracked candidate can be
  deleted or not be a regular file. Check before opening and handle races.
- On builds with the Git coverage fix, read summary.reposCoverage alongside
  scanComplete and hadErrors; coverage only describes Git target enumeration.
  A partial scan or a scan with no valid Git targets can exit 0. Do not treat
  a missing reposCoverage field as evidence that all Git targets were covered.
- linux-test.sh and windows-test.bat test the bundled pair without installing
  it. test-nin.cmd runs only nin checks. They use synthetic inputs rather than
  extracting commands from docs or comparing old logs. Retired test inputs
  and base logs remain on master, not in this checkout.
- Legacy benchmark, file-style, process-list, and example/test scripts that
  depended on the old CLI or executed generated commands are retired. Their
  originals remain on master. The pskill.bat and HTML generator stubs stop
  without running commands. Use the current smoke tests and built-in help.
