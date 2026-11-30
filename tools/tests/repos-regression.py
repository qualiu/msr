#!/usr/bin/env python3
"""Check Git coverage and candidate listing on an exact msr release binary."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile


def require(condition, label, actual):
    if not condition:
        raise RuntimeError(f"{label}: {actual}")


def check_repos(msr, workspace, env):
    valid = workspace / "valid"
    for name in ("valid", "empty", "not-git", "also-not-git"):
        (workspace / name).mkdir()

    def git(directory, *arguments):
        subprocess.run(
            ["git", "-C", str(directory), *arguments],
            env=env, check=True, capture_output=True, timeout=30,
        )

    git(valid, "init", "-q", "--template=")
    git(workspace / "empty", "init", "-q", "--template=")
    (valid / "live file.txt").write_bytes(b"probe marker\n" * 256)
    (valid / "deleted.txt").write_bytes(b"tracked\n")
    git(valid, "add", "--", "live file.txt", "deleted.txt")
    (valid / "deleted.txt").unlink()
    (valid / "untracked.txt").write_bytes(b"untracked\n")

    def run(targets, *arguments):
        proc = subprocess.run(
            [str(msr), "--ignore-env=all", "--repos", targets,
             "--output-format", "jsonl", "--unix-slash=1", "-C", *arguments],
            cwd=workspace, env=env, capture_output=True, timeout=30,
        )
        label = f"{targets} {' '.join(arguments)}"
        events = [json.loads(line) for line in proc.stdout.splitlines()]
        require(
            events and events[0].get("schema") == "msr.search.v1"
            and events[-1].get("type") == "summary",
            f"{label}: missing JSONL metadata or final summary", proc.stderr,
        )
        return proc, events, label

    def check(targets, arguments, state, initialized, skipped, failed, rows,
              diagnostics=(), complete=False):
        proc, events, label = run(targets, *arguments)
        summary = events[-1]
        coverage = {
            "state": state, "requested": initialized + skipped + failed,
            "initialized": initialized, "skipped": skipped, "failed": failed,
            "unattempted": 0,
        }
        require(summary.get("reposCoverage") == coverage,
                f"{label}: wrong Git target coverage", summary.get("reposCoverage"))
        raw_status = -1 if failed else rows
        status_mask = 0xFFFFFFFF if os.name == "nt" else 0xFF
        shell_status = raw_status & status_mask
        actual = (summary.get("scanComplete"), summary.get("hadErrors"),
                  summary.get("rawReturnValue"), summary.get("resultRows"),
                  proc.returncode & status_mask)
        require(actual == (complete, bool(failed), raw_status, rows, shell_status),
                f"{label}: wrong summary or process status", actual)
        actual_diagnostics = [
            (event.get("targetId"), event.get("path"), event.get("code"), event.get("stage"))
            for event in events if event.get("type") == "diagnostic" and "targetId" in event
        ]
        require(actual_diagnostics == list(diagnostics),
                f"{label}: wrong target diagnostics", actual_diagnostics)
        initialized_events = [event for event in events if event.get("type") == "repo-target"]
        require(len(initialized_events) == initialized,
                f"{label}: wrong initialized targets", initialized_events)
        return events

    def skipped_target(target_id, path):
        return target_id, path, "repos-skipped", "git-ls-files"

    tracked = ("-l", "--git-ls-args", '--no-others -- "live file.txt"')
    for arguments, rows in ((tracked, 1), (("-x", "probe marker"), 256)):
        for targets, target_id in (("valid,not-git", 2), ("not-git,valid", 1)):
            check(targets, arguments, "partial", 1, 1, 0, rows,
                  [skipped_target(target_id, "not-git")])
        check("not-git", arguments, "no-valid-targets", 0, 1, 0, 0,
              [skipped_target(1, "not-git")])
        check("not-git,also-not-git", arguments, "no-valid-targets", 0, 2, 0, 0,
              [skipped_target(1, "not-git"), skipped_target(2, "also-not-git")])

    check("empty", ("-l",), "complete", 1, 0, 0, 0, complete=True)
    check("valid", ("-x", "no such match"), "complete", 1, 0, 0, 0, complete=True)
    check("valid", ("-l", "--git-ls-args=--no-such-fixture-option"),
          "no-valid-targets", 0, 0, 1, 0,
          [(1, "valid", "repos-error", "git-ls-files")])

    for git_arguments, expected in (
        (None, {"live file.txt", "deleted.txt", "untracked.txt"}),
        ("--no-others", {"live file.txt", "deleted.txt"}),
        ("--no-others --no-cached --deleted", {"deleted.txt"}),
    ):
        options = ("--git-ls-args", git_arguments) if git_arguments is not None else ()
        events = check("valid", ("-l", *options), "complete", 1, 0, 0,
                       len(expected), complete=True)
        paths = {Path(event["path"]).name for event in events if event.get("type") == "file"}
        require(paths == expected, f"-l {options}: wrong Git candidates", paths)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("msr", type=Path, help="Path to the msr binary to test.")
    parser.add_argument("sha256", help="Expected SHA-256 from the candidate manifest.")
    args = parser.parse_args()
    if not re.fullmatch(r"[0-9a-fA-F]{64}", args.sha256):
        parser.error("sha256 must be 64 hexadecimal digits")

    msr = args.msr.resolve()
    env = {key: value for key, value in os.environ.items() if not key.upper().startswith("GIT_")}
    env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    try:
        digest = hashlib.sha256(msr.read_bytes()).hexdigest()
        require(digest == args.sha256.lower(), "SHA-256 mismatch", digest)
        with tempfile.TemporaryDirectory(prefix="msr-repos-regression-") as name:
            check_repos(msr, Path(name), env)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        parser.exit(1, f"Git coverage regression failed: {error}\n")
    print(f"Git coverage and candidate listing passed (SHA-256 {digest}).")


if __name__ == "__main__":
    main()
