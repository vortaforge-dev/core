#!/usr/bin/env python3
"""Tests for scripts/ops/bdebug.sh, run as a shell script, offline.

Covers static analysis checks (missing arguments, non-existent targets, syntax
errors via `bash -n`, missing shebang warnings, and dangerous `rm -rf` with
variables) as well as interactive runtime execution tracing (`bash -eu -x`)
including user confirmation prompts (`y`/`n`), line tracing output, exit code
propagation, and unset variable detection.

Run:  python3 scripts/tests/test_bdebug.py
"""
from __future__ import annotations

import re
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts" / "ops" / "bdebug.sh"

ANSI_ESCAPE_RE = re.compile(r"\x1b\[[0-9;]*m")


def strip_ansi(text: str) -> str:
    """Remove ANSI color sequences so assertions remain clean and readable."""
    return ANSI_ESCAPE_RE.sub("", text)


def run_bdebug(
    *args: str,
    cwd: Path,
    stdin_input: str | None = None,
) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["bash", str(SCRIPT), *args],
        input=stdin_input,
        capture_output=True,
        text=True,
        timeout=30,
        cwd=cwd,
    )


class TestStaticAnalysis(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _write_target(self, name: str, content: str) -> Path:
        target = self.dir / name
        target.write_text(content, encoding="utf-8")
        return target

    def test_script_itself_is_syntactically_valid(self):
        result = subprocess.run(
            ["bash", "-n", str(SCRIPT)],
            capture_output=True,
            text=True,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_missing_argument_exits_with_usage(self):
        result = run_bdebug(cwd=self.dir)
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Usage:", combined)

    def test_nonexistent_file_exits_with_error(self):
        missing = self.dir / "does_not_exist.sh"
        result = run_bdebug(str(missing), cwd=self.dir)
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("not found", combined)

    def test_syntax_error_aborts_before_runtime_prompt(self):
        broken = self._write_target(
            "broken.sh",
            "#!/bin/bash\nif [ -z \"$1\" ]; then\n    echo 'unclosed if'\n",
        )
        result = run_bdebug(str(broken), cwd=self.dir)
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Syntax error detected", combined)
        self.assertNotIn("Do you want to run the script", combined)

    def test_missing_shebang_emits_warning(self):
        no_shebang = self._write_target(
            "no_shebang.sh",
            "echo 'hello world'\n",
        )
        result = run_bdebug(str(no_shebang), cwd=self.dir, stdin_input="n\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertIn("Missing shebang line", combined)

    def test_dangerous_rm_rf_with_variable_emits_critical_warning(self):
        dangerous = self._write_target(
            "dangerous.sh",
            "#!/bin/bash\nTARGET_DIR=\"\"\nrm -rf \"$TARGET_DIR/data\"\n",
        )
        result = run_bdebug(str(dangerous), cwd=self.dir, stdin_input="n\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertIn("[CRITICAL WARNING] Line 3:", combined)
        self.assertIn("rm -rf", combined)

    def test_safe_rm_rf_literal_path_does_not_trigger_warning(self):
        safe = self._write_target(
            "safe_rm.sh",
            "#!/bin/bash\nrm -rf /tmp/static-build-cache\n",
        )
        result = run_bdebug(str(safe), cwd=self.dir, stdin_input="n\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertNotIn("CRITICAL WARNING", combined)


class TestRuntimeTracing(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _write_target(self, name: str, content: str) -> Path:
        target = self.dir / name
        target.write_text(content, encoding="utf-8")
        return target

    def test_declining_prompt_cancels_without_executing_target(self):
        marker = self.dir / "executed.marker"
        target = self._write_target(
            "side_effect.sh",
            f"#!/bin/bash\ntouch '{marker}'\n",
        )
        result = run_bdebug(str(target), cwd=self.dir, stdin_input="n\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertIn("Execution cancelled.", combined)
        self.assertFalse(marker.exists(), "target script ran despite 'n' confirmation")

    def test_confirming_prompt_traces_lines_and_succeeds(self):
        target = self._write_target(
            "healthy.sh",
            "#!/bin/bash\nGREETING='ok'\necho \"$GREETING\"\n",
        )
        result = run_bdebug(str(target), cwd=self.dir, stdin_input="y\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertIn("+ [Line 2]", combined)
        self.assertIn("+ [Line 3]", combined)
        self.assertIn("Script completed successfully (Exit code: 0).", combined)

    def test_runtime_catches_unset_variable_via_set_u(self):
        target = self._write_target(
            "unset_var.sh",
            "#!/bin/bash\necho \"$UNDEFINED_VARIABLE_XYZ\"\necho 'should_not_reach'\n",
        )
        result = run_bdebug(str(target), cwd=self.dir, stdin_input="y\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertIn("unbound variable", combined)
        self.assertNotIn("should_not_reach", combined)
        self.assertIn("Script failed with error (Exit code:", combined)

    def test_runtime_stops_on_nonzero_exit_via_set_e(self):
        target = self._write_target(
            "failing_cmd.sh",
            "#!/bin/bash\nfalse\necho 'unreachable_line'\n",
        )
        result = run_bdebug(str(target), cwd=self.dir, stdin_input="y\n")
        combined = strip_ansi(result.stdout + result.stderr)
        self.assertEqual(result.returncode, 0, combined)
        self.assertNotIn("unreachable_line", combined)
        self.assertIn("Script failed with error (Exit code: 1).", combined)


if __name__ == "__main__":
    unittest.main(verbosity=2)