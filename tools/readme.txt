msr and nin migration notes
===========================

See the root README for installation. The installed binaries provide their own
option reference: use --help brief, --help topics, or --help TOPIC. Historical
screenshots and base test logs are not expected-output fixtures for this batch.

msr
---
- Give -r an explicit input source, such as -rp ./notes. Document paths with
  --paths or -p; --path is a compatibility spelling.
- Empty patterns and the bare -t . and --nt . probes are rejected. Use ^. when
  you mean a nonempty line. Negative line numbers, bad ranges, and a zero
  divisor in --exit are rejected.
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

Scripts and tests
-----------------
- A positive status can be a result count, and POSIX truncates that count to
  eight bits. For automation, use deliberate --exit rules and check stderr.
  Use the structured report fields from --help reports rather than parsing the
  layout of a summary or help page.
- linux-test.sh uses only temporary synthetic input and the verified bundled
  pair. windows-test.bat is a smoke test for the verified pair installed on PATH.
  Neither executes commands extracted from docs or compares old golden logs.
- psall.bat remains a legacy process-list helper and has not been validated
  against the current Windows pair. pskill.bat and the historical HTML help
  generator are disabled on this branch. Their old versions remain on master.
