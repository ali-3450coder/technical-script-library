"""Cross-platform automated test suite for repository scripts and templates."""

from __future__ import annotations

import getpass
import json
import os
import socket
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
HARDWARE_REPORT_PS1 = REPO_ROOT / "scripts" / "hardware" / "hardware-report.ps1"
HARDWARE_REPORT_SH = REPO_ROOT / "scripts" / "hardware" / "hardware-report.sh"
OPEN_PORTS_PS1 = REPO_ROOT / "scripts" / "network" / "open-ports.ps1"
OPEN_PORTS_SH = REPO_ROOT / "scripts" / "network" / "open-ports.sh"
NET_DIAGNOSE_PS1 = REPO_ROOT / "scripts" / "network" / "net-diagnose.ps1"
NET_DIAGNOSE_SH = REPO_ROOT / "scripts" / "network" / "net-diagnose.sh"
SSH_AUDIT_PS1 = REPO_ROOT / "scripts" / "network" / "ssh-audit.ps1"
SSH_AUDIT_SH = REPO_ROOT / "scripts" / "network" / "ssh-audit.sh"
ADMIN_REPORT_PS1 = REPO_ROOT / "scripts" / "security" / "admin-report.ps1"
ADMIN_REPORT_SH = REPO_ROOT / "scripts" / "security" / "admin-report.sh"
FOLDER_INTEGRITY_PS1 = REPO_ROOT / "scripts" / "security" / "folder-integrity.ps1"
FOLDER_INTEGRITY_SH = REPO_ROOT / "scripts" / "security" / "folder-integrity.sh"
LARGE_FILES_PS1 = REPO_ROOT / "scripts" / "system" / "large-files.ps1"
LARGE_FILES_SH = REPO_ROOT / "scripts" / "system" / "large-files.sh"
SYSTEM_HEALTH_PS1 = REPO_ROOT / "scripts" / "system" / "system-health.ps1"
SYSTEM_HEALTH_SH = REPO_ROOT / "scripts" / "system" / "system-health.sh"
VERIFIED_BACKUP_PS1 = REPO_ROOT / "scripts" / "system" / "verified-backup.ps1"
VERIFIED_BACKUP_SH = REPO_ROOT / "scripts" / "system" / "verified-backup.sh"
TEMPLATE_PS1 = REPO_ROOT / "templates" / "script.ps1"

EPHEMERAL_SERVER_CODE = (
    "import http.server, socketserver, sys\n"
    "class QuietHandler(http.server.BaseHTTPRequestHandler):\n"
    "    def do_HEAD(self):\n"
    "        self.send_response(200)\n"
    "        self.end_headers()\n"
    "    def log_message(self, *args): pass\n"
    "class Server(socketserver.TCPServer):\n"
    "    allow_reuse_address = True\n"
    "with Server(('127.0.0.1', 0), QuietHandler) as httpd:\n"
    "    print(httpd.server_address[1], flush=True)\n"
    "    httpd.serve_forever()\n"
)


def _git_ls_files(pattern: str) -> list[Path]:
    result = subprocess.run(
        ["git", "ls-files", "-z", pattern],
        cwd=REPO_ROOT,
        capture_output=True,
        check=True,
    )
    return [REPO_ROOT / p for p in result.stdout.decode("utf-8").split("\0") if p]


def _start_ephemeral_server() -> tuple[subprocess.Popen[str], int]:
    proc = subprocess.Popen(
        [sys.executable, "-u", "-c", EPHEMERAL_SERVER_CODE],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    assert proc.stdout is not None
    port_line = proc.stdout.readline().strip()
    if not port_line:
        stderr = proc.stderr.read() if proc.stderr else ""
        proc.kill()
        proc.wait(timeout=5)
        raise RuntimeError(f"Ephemeral server failed to start: {stderr}")
    return proc, int(port_line)


def _stop_process(proc: subprocess.Popen[str]) -> None:
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait(timeout=5)
    for stream in (proc.stdout, proc.stderr):
        if stream is not None:
            stream.close()


def _find_unused_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.bind(("127.0.0.1", 0))
        return int(sock.getsockname()[1])


def _run_ps_file(
    script: Path,
    *args: str,
    env: dict[str, str] | None = None,
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-File",
            str(script),
            *args,
        ],
        cwd=REPO_ROOT,
        env=env,
        stdin=subprocess.DEVNULL,
        capture_output=True,
        encoding="oem",  # Windows PowerShell writes redirected output in the OEM code page.
        errors="replace",
        timeout=30,
    )


def _run_ps_command(command: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [
            "powershell",
            "-NoProfile",
            "-ExecutionPolicy",
            "Bypass",
            "-Command",
            command,
        ],
        cwd=REPO_ROOT,
        stdin=subprocess.DEVNULL,
        capture_output=True,
        encoding="oem",  # Windows PowerShell writes redirected output in the OEM code page.
        errors="replace",
        timeout=30,
    )


class TestRepoHygiene(unittest.TestCase):
    """Cross-platform encoding, line-ending, and executable-bit hygiene checks."""

    def test_ps1_files_are_ascii_no_bom_crlf(self) -> None:
        ps1_files = _git_ls_files("*.ps1")
        self.assertGreater(len(ps1_files), 0)
        for path in ps1_files:
            raw = path.read_bytes()
            self.assertFalse(
                raw.startswith(b"\xef\xbb\xbf"),
                f"{path} must not have a UTF-8 BOM",
            )
            non_ascii = [b for b in raw if b > 127]
            self.assertEqual(
                non_ascii,
                [],
                f"{path} must be ASCII-only (found {len(non_ascii)} non-ASCII bytes)",
            )
            self.assertEqual(
                raw.replace(b"\r\n", b"").count(b"\n"),
                0,
                f"{path} must use CRLF line endings only",
            )
            self.assertTrue(
                raw.endswith(b"\r\n"),
                f"{path} must end with CRLF",
            )

    def test_sh_files_are_no_bom_lf_and_executable(self) -> None:
        result = subprocess.run(
            ["git", "ls-files", "-s", "*.sh"],
            cwd=REPO_ROOT,
            capture_output=True,
            text=True,
            check=True,
        )
        entries = [line for line in result.stdout.splitlines() if line.strip()]
        self.assertGreater(len(entries), 0)
        for entry in entries:
            meta, rel_path = entry.split("\t", 1)
            mode = meta.split()[0]
            self.assertEqual(
                mode,
                "100755",
                f"{rel_path} must have git executable mode 100755 (got {mode})",
            )
            path = REPO_ROOT / rel_path
            raw = path.read_bytes()
            self.assertFalse(
                raw.startswith(b"\xef\xbb\xbf"),
                f"{rel_path} must not have a UTF-8 BOM",
            )
            self.assertEqual(
                raw.count(b"\r"),
                0,
                f"{rel_path} must use LF line endings only",
            )
            self.assertTrue(
                raw.endswith(b"\n"),
                f"{rel_path} must end with LF",
            )
            self.assertTrue(
                raw.startswith(b"#!/usr/bin/env bash\n"),
                f"{rel_path} must start with #!/usr/bin/env bash",
            )


@unittest.skipUnless(sys.platform == "win32", "Windows PowerShell 5.1 tests")
class TestWindowsScripts(unittest.TestCase):
    """Live Windows PowerShell 5.1 tests for scripts and templates."""

    def test_all_ps1_parse_cleanly_in_ps51(self) -> None:
        ps1_files = _git_ls_files("*.ps1")
        self.assertGreater(len(ps1_files), 0)
        script = (
            "$failed = $false; "
            "Get-ChildItem -Path scripts, templates -Recurse -Filter *.ps1 | ForEach-Object { "
            "  $errors = $null; "
            "  [void][System.Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$errors); "
            "  foreach ($e in $errors) { Write-Output ($_.FullName + ': ' + $e.Message); $failed = $true } "
            "}; "
            "if ($failed) { exit 1 }"
        )
        res = _run_ps_command(script)
        self.assertEqual(res.returncode, 0, f"Parse errors:\n{res.stdout}\n{res.stderr}")

    def test_open_ports_default_pipeline_composable(self) -> None:
        cmd = (
            f"$rows = @(& '{OPEN_PORTS_PS1}'); "
            "if ($rows.Count -eq 0) { 'EMPTY' } "
            "elseif ($rows[0] -is [pscustomobject]) { "
            "  $rows[0] | Select-Object Port, Address, PID, Process | ConvertTo-Json -Compress "
            "} else { throw ('Unexpected output type: ' + $rows[0].GetType().FullName) }"
        )
        res = _run_ps_command(cmd)
        self.assertEqual(res.returncode, 0, res.stderr)
        out = res.stdout.strip()
        if out != "EMPTY":
            item = json.loads(out)
            self.assertEqual(set(item.keys()), {"Port", "Address", "PID", "Process"})
            self.assertIsInstance(item["Port"], int)
            self.assertIsInstance(item["PID"], int)

    def test_open_ports_json_all_and_empty_port(self) -> None:
        res_all = _run_ps_file(OPEN_PORTS_PS1, "-Json")
        self.assertEqual(res_all.returncode, 0, res_all.stderr)
        all_items = json.loads(res_all.stdout)
        self.assertIsInstance(all_items, list)
        if all_items:
            self.assertEqual(
                set(all_items[0].keys()),
                {"Port", "Address", "PID", "Process"},
            )

        unused = _find_unused_port()
        res_empty = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(unused), "-Json")
        self.assertEqual(res_empty.returncode, 0, res_empty.stderr)
        self.assertEqual(json.loads(res_empty.stdout), [])

    def test_open_ports_invalid_ports(self) -> None:
        for bad in ("0", "65536", "-1", "abc"):
            with self.subTest(port=bad):
                res = _run_ps_file(OPEN_PORTS_PS1, "-Port", bad)
                self.assertNotEqual(res.returncode, 0)
                self.assertTrue(res.stderr.strip(), f"Expected stderr for -Port {bad}")

    def test_open_ports_flag_validation(self) -> None:
        cases = [
            (("-Close",), "-Close requires -Port"),
            (("-Port", "8080", "-Close", "-Json"), "Use either -Close or -Json"),
            (("-DryRun",), "-DryRun requires -Close"),
            (("-Yes",), "-Yes requires -Close"),
            (("-Port", "8080", "-Close", "-DryRun", "-Yes"), "Use either -DryRun or -Yes"),
        ]
        for args, expected_err in cases:
            with self.subTest(args=args):
                res = _run_ps_file(OPEN_PORTS_PS1, *args)
                self.assertEqual(res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}")
                self.assertIn(expected_err, res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_open_ports_protected_system_process_refused(self) -> None:
        res_all = _run_ps_file(OPEN_PORTS_PS1, "-Json")
        self.assertEqual(res_all.returncode, 0, res_all.stderr)
        items = json.loads(res_all.stdout)
        target = next(
            (
                item
                for item in items
                if item["Port"] in (445, 135)
                and (item["PID"] <= 4 or item["Process"] in ("System", "svchost"))
            ),
            None,
        )
        if target is None:
            target = next((item for item in items if item["PID"] <= 4), None)
        if target is None:
            self.skipTest("No listening system process port found to test refusal")

        res = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(target["Port"]), "-Close")
        self.assertEqual(res.returncode, 1, f"stdout={res.stdout!r} stderr={res.stderr!r}")
        self.assertEqual(res.stdout.strip(), "")
        self.assertIn("Refused:", res.stderr)
        self.assertIn("system process", res.stderr)

    def test_open_ports_ephemeral_server_lifecycle(self) -> None:
        proc, port = _start_ephemeral_server()
        try:
            res_list = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port))
            self.assertEqual(res_list.returncode, 0, res_list.stderr)
            self.assertIn(str(port), res_list.stdout)
            self.assertIn(str(proc.pid), res_list.stdout)

            res_json = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port), "-Json")
            self.assertEqual(res_json.returncode, 0, res_json.stderr)
            items = json.loads(res_json.stdout)
            self.assertEqual(len(items), 1)
            self.assertEqual(items[0]["Port"], port)
            self.assertEqual(items[0]["Address"], "127.0.0.1")
            self.assertEqual(items[0]["PID"], proc.pid)
            self.assertTrue(items[0]["Process"])

            res_dry = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port), "-Close", "-DryRun")
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: would stop", res_dry.stdout)
            self.assertIsNone(proc.poll())

            res_whatif = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port), "-Close", "-WhatIf")
            self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
            self.assertIsNone(proc.poll())

            res_non_tty = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port), "-Close")
            self.assertEqual(res_non_tty.returncode, 2, res_non_tty.stderr)
            self.assertIn("Confirmation required in non-interactive mode", res_non_tty.stderr)
            self.assertNotIn("NullReferenceException", res_non_tty.stderr)
            self.assertIsNone(proc.poll())

            res_close = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port), "-Close", "-Yes")
            self.assertEqual(res_close.returncode, 0, res_close.stderr)
            self.assertIn("Stopped ", res_close.stdout)
            proc.wait(timeout=10)

            res_after = _run_ps_file(OPEN_PORTS_PS1, "-Port", str(port), "-Json")
            self.assertEqual(res_after.returncode, 0, res_after.stderr)
            self.assertEqual(json.loads(res_after.stdout), [])
        finally:
            _stop_process(proc)

    def test_system_health_pipeline_and_json(self) -> None:
        cmd = (
            f"$r = & '{SYSTEM_HEALTH_PS1}'; "
            "if (-not ($r -is [pscustomobject])) { throw 'Not a PSCustomObject' }; "
            "$r | ConvertTo-Json -Compress"
        )
        res_pipe = _run_ps_command(cmd)
        self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
        data = json.loads(res_pipe.stdout)
        self.assertEqual(set(data.keys()), {"Timestamp", "OS", "FreeGB_C"})
        self.assertIsInstance(data["FreeGB_C"], (int, float))
        self.assertGreaterEqual(data["FreeGB_C"], 0)

        res_json = _run_ps_file(SYSTEM_HEALTH_PS1, "-Json")
        self.assertEqual(res_json.returncode, 0, res_json.stderr)
        data2 = json.loads(res_json.stdout)
        self.assertEqual(set(data2.keys()), {"Timestamp", "OS", "FreeGB_C"})
        self.assertTrue(data2["OS"])

    def test_system_health_dry_run_whatif_and_conflicts(self) -> None:
        res_dry = _run_ps_file(SYSTEM_HEALTH_PS1, "-DryRun")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_whatif = _run_ps_file(SYSTEM_HEALTH_PS1, "-WhatIf")
        self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_whatif.stdout)

        for flags in (("-Json", "-DryRun"), ("-Json", "-WhatIf")):
            with self.subTest(flags=flags):
                res = _run_ps_file(SYSTEM_HEALTH_PS1, *flags)
                self.assertEqual(res.returncode, 2, res.stderr)
                self.assertIn("Use either -Json or -DryRun.", res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_template_script_ps1(self) -> None:
        res_ok = _run_ps_file(TEMPLATE_PS1)
        self.assertEqual(res_ok.returncode, 0, res_ok.stderr)
        self.assertIn("Template OK.", res_ok.stdout)

        res_dry = _run_ps_file(TEMPLATE_PS1, "-DryRun")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_whatif = _run_ps_file(TEMPLATE_PS1, "-WhatIf")
        self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
        self.assertNotIn("Template OK.", res_whatif.stdout)

    def test_admin_report_pipeline_json_and_help(self) -> None:
        cmd = (
            f"$rows = @(& '{ADMIN_REPORT_PS1}'); "
            "if ($rows.Count -lt 1) { throw 'Expected at least one administrator account' }; "
            "if (-not ($rows[0] -is [pscustomobject])) { "
            "  throw ('Unexpected output type: ' + $rows[0].GetType().FullName) "
            "}; "
            "$rows[0] | Select-Object Name, Type, Source, Enabled | ConvertTo-Json -Compress"
        )
        res_pipe = _run_ps_command(cmd)
        self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
        first = json.loads(res_pipe.stdout)
        self.assertEqual(set(first.keys()), {"Name", "Type", "Source", "Enabled"})
        self.assertTrue(first["Name"])
        self.assertIsInstance(first["Enabled"], (bool, type(None)))

        res_json = _run_ps_file(ADMIN_REPORT_PS1, "-Json")
        self.assertEqual(res_json.returncode, 0, res_json.stderr)
        items = json.loads(res_json.stdout)
        self.assertIsInstance(items, list)
        self.assertGreaterEqual(len(items), 1)
        for item in items:
            self.assertEqual(set(item.keys()), {"Name", "Type", "Source", "Enabled"})
            self.assertTrue(item["Name"])
            self.assertIsInstance(item["Enabled"], (bool, type(None)))

        res_help = _run_ps_command(
            f"(Get-Help '{ADMIN_REPORT_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("admin-report.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

    def test_admin_report_dry_run_whatif_and_conflicts(self) -> None:
        res_dry = _run_ps_file(ADMIN_REPORT_PS1, "-DryRun")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_whatif = _run_ps_file(ADMIN_REPORT_PS1, "-WhatIf")
        self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_whatif.stdout)

        for flags in (("-Json", "-DryRun"), ("-Json", "-WhatIf")):
            with self.subTest(flags=flags):
                res = _run_ps_file(ADMIN_REPORT_PS1, *flags)
                self.assertEqual(res.returncode, 2, res.stderr)
                self.assertIn("Use either -Json or -DryRun.", res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_folder_integrity_validation_and_help(self) -> None:
        res_help = _run_ps_command(
            f"(Get-Help '{FOLDER_INTEGRITY_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("folder-integrity.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "hedef klasor"
            root.mkdir()
            manifest_ok = Path(tmp) / "ozet.sha256"
            manifest_inside = root / "ozet.sha256"

            cases = [
                (("-Manifest", str(manifest_ok)), "-Path is required"),
                (("-Path", str(root)), "-Manifest is required"),
                (
                    ("-Path", str(Path(tmp) / "yok"), "-Manifest", str(manifest_ok)),
                    "target directory not found",
                ),
                (
                    ("-Path", str(root), "-Manifest", str(manifest_inside), "-Mode", "Create"),
                    "outside the target directory",
                ),
                (
                    ("-Path", str(root), "-Manifest", str(manifest_ok), "-Mode", "Verify", "-Force"),
                    "-Force is only valid",
                ),
                (
                    ("-Path", str(root), "-Manifest", str(manifest_ok), "-Json", "-DryRun"),
                    "Use either -Json or -DryRun.",
                ),
                (
                    ("-Path", str(root), "-Manifest", str(manifest_ok), "-Json", "-WhatIf"),
                    "Use either -Json or -DryRun.",
                ),
            ]
            for args, expected_err in cases:
                with self.subTest(args=args):
                    res = _run_ps_file(FOLDER_INTEGRITY_PS1, *args)
                    self.assertEqual(
                        res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                    )
                    self.assertIn(expected_err, res.stderr)
                    self.assertEqual(res.stdout.strip(), "")

    def test_folder_integrity_create_verify_diff_turkish_and_spaces(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "deneme klasor"
            root.mkdir()
            f_tr = root / "rapor örneği.txt"
            f_sp = root / "ikinci dosya.txt"
            f_del = root / "silinecek.txt"
            f_tr.write_text("ilk icerik\n", encoding="utf-8")
            f_sp.write_text("ikinci icerik\n", encoding="utf-8")
            f_del.write_text("silinecek icerik\n", encoding="utf-8")
            manifest = Path(tmp) / "manifest.sha256"

            res_dry = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Create",
                "-DryRun",
            )
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: would hash 3 file(s)", res_dry.stdout)
            self.assertFalse(manifest.exists())

            res_create = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Create",
                "-Json",
            )
            self.assertEqual(res_create.returncode, 0, res_create.stderr)
            created = json.loads(res_create.stdout)
            self.assertEqual(created["Mode"], "Create")
            self.assertEqual(created["FileCount"], 3)
            self.assertTrue(manifest.is_file())
            self.assertFalse(manifest.read_bytes().startswith(b"\xef\xbb\xbf"))

            res_no_force = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Create",
            )
            self.assertEqual(res_no_force.returncode, 2, res_no_force.stderr)
            self.assertIn("-Force", res_no_force.stderr)

            res_force = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Create",
                "-Force",
                "-Json",
            )
            self.assertEqual(res_force.returncode, 0, res_force.stderr)
            self.assertEqual(json.loads(res_force.stdout)["FileCount"], 3)

            res_clean_json = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Verify",
                "-Json",
            )
            self.assertEqual(res_clean_json.returncode, 0, res_clean_json.stderr)
            clean = json.loads(res_clean_json.stdout)
            self.assertEqual(clean["Mode"], "Verify")
            self.assertEqual(clean["Status"], "ok")
            self.assertEqual(clean["Modified"], [])
            self.assertEqual(clean["Added"], [])
            self.assertEqual(clean["Removed"], [])

            res_clean_text = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Verify",
            )
            self.assertEqual(res_clean_text.returncode, 0, res_clean_text.stderr)
            self.assertIn("OK: All 3 files match the manifest.", res_clean_text.stdout)

            # Mutate: modify 1, delete 1, add 1.
            f_tr.write_text("degisen icerik\n", encoding="utf-8")
            f_del.unlink()
            f_add = root / "yeni dosya ş.txt"
            f_add.write_text("eklenen icerik\n", encoding="utf-8")

            res_diff_json = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(manifest),
                "-Mode",
                "Verify",
                "-Json",
            )
            self.assertEqual(res_diff_json.returncode, 1, res_diff_json.stderr)
            diff = json.loads(res_diff_json.stdout)
            self.assertEqual(diff["Status"], "changed")
            self.assertEqual(diff["Modified"], ["rapor örneği.txt"])
            self.assertEqual(diff["Added"], ["yeni dosya ş.txt"])
            self.assertEqual(diff["Removed"], ["silinecek.txt"])

            cmd_pipe = (
                f"$rows = @(& '{FOLDER_INTEGRITY_PS1}' -Path '{root}' -Manifest '{manifest}' -Mode Verify); "
                "$rc = $LASTEXITCODE; "
                "if ($rc -ne 1) { throw ('Expected exit 1, got ' + $rc) }; "
                "if ($rows.Count -ne 3) { throw ('Expected 3 rows, got ' + $rows.Count) }; "
                "if (-not ($rows[0] -is [pscustomobject])) { throw 'Not a PSCustomObject' }; "
                "$rows | ForEach-Object { $_.Status } | ConvertTo-Json -Compress"
            )
            res_pipe = _run_ps_command(cmd_pipe)
            self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
            self.assertEqual(json.loads(res_pipe.stdout), ["Modified", "Added", "Removed"])

            # Differences must reach the screen; exit used to discard the buffered table.
            res_view = _run_ps_file(
                FOLDER_INTEGRITY_PS1, "-Path", str(root), "-Manifest", str(manifest), "-Mode", "Verify"
            )
            self.assertEqual(res_view.returncode, 1, res_view.stderr)
            for label in ("Modified", "Added", "Removed", "silinecek.txt"):
                self.assertIn(label, res_view.stdout)

            bad_manifest = Path(tmp) / "bad.sha256"
            bad_manifest.write_text("not-a-sha256  foo.txt\n", encoding="utf-8")
            res_bad = _run_ps_file(
                FOLDER_INTEGRITY_PS1,
                "-Path",
                str(root),
                "-Manifest",
                str(bad_manifest),
                "-Mode",
                "Verify",
            )
            self.assertEqual(res_bad.returncode, 2, res_bad.stderr)
            self.assertIn("malformed manifest", res_bad.stderr)

    def test_large_files_validation_dry_run_and_help(self) -> None:
        res_help = _run_ps_command(
            f"(Get-Help '{LARGE_FILES_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("large-files.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "deneme klasor"
            root.mkdir()
            not_a_dir = Path(tmp) / "dosya.txt"
            not_a_dir.write_text("merhaba\n", encoding="utf-8")

            res_dry = _run_ps_file(LARGE_FILES_PS1, "-Path", str(root), "-DryRun")
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

            res_whatif = _run_ps_file(LARGE_FILES_PS1, "-Path", str(root), "-WhatIf")
            self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
            self.assertIn("Dry-Run: No system changes performed.", res_whatif.stdout)

            bad_cases = [
                (("-Path", str(Path(tmp) / "olmayan")), "target directory not found"),
                (("-Path", str(not_a_dir)), "target directory not found"),
                (("-Path", str(root), "-Top", "0"), "-Top must be a positive integer"),
                (("-Path", str(root), "-Top", "-5"), "-Top must be a positive integer"),
                (("-Path", str(root), "-Json", "-DryRun"), "Use either -Json or -DryRun."),
                (("-Path", str(root), "-Json", "-WhatIf"), "Use either -Json or -DryRun."),
            ]
            for args, expected_err in bad_cases:
                with self.subTest(args=args):
                    res = _run_ps_file(LARGE_FILES_PS1, *args)
                    self.assertEqual(
                        res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                    )
                    self.assertIn(expected_err, res.stderr)
                    self.assertEqual(res.stdout.strip(), "")

    def test_large_files_ranking_turkish_spaces_empty_and_pipeline(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            empty_dir = Path(tmp) / "bos klasor"
            empty_dir.mkdir()

            res_empty_json = _run_ps_file(LARGE_FILES_PS1, "-Path", str(empty_dir), "-Json")
            self.assertEqual(res_empty_json.returncode, 0, res_empty_json.stderr)
            self.assertEqual(json.loads(res_empty_json.stdout), [])

            res_empty_text = _run_ps_file(LARGE_FILES_PS1, "-Path", str(empty_dir))
            self.assertEqual(res_empty_text.returncode, 0, res_empty_text.stderr)
            self.assertIn("No files found.", res_empty_text.stdout)

            root = Path(tmp) / "veri klasörü"
            sub = root / "alt klasör"
            sub.mkdir(parents=True)
            (root / "büyük rapor.bin").write_bytes(b"a" * 1_572_864)
            (sub / "orta dosya.txt").write_bytes(b"b" * 524_288)
            (root / "küçük.txt").write_bytes(b"c" * 4_096)
            (root / "b-esit.txt").write_bytes(b"d" * 4_096)
            (root / "a-esit.txt").write_bytes(b"e" * 4_096)

            res_all = _run_ps_file(LARGE_FILES_PS1, "-Path", str(root), "-Json")
            self.assertEqual(res_all.returncode, 0, res_all.stderr)
            items = json.loads(res_all.stdout)
            self.assertEqual(len(items), 5)
            self.assertEqual(
                [item["Path"] for item in items],
                [
                    "büyük rapor.bin",
                    "alt klasör/orta dosya.txt",
                    "a-esit.txt",
                    "b-esit.txt",
                    "küçük.txt",
                ],
            )
            self.assertEqual(items[0]["SizeBytes"], 1_572_864)
            self.assertEqual(items[0]["SizeMB"], 1.5)
            self.assertEqual(items[1]["SizeBytes"], 524_288)
            self.assertEqual(items[1]["SizeMB"], 0.5)
            self.assertEqual(items[2]["SizeBytes"], 4_096)
            self.assertEqual(items[2]["SizeMB"], 0.0)

            res_top2 = _run_ps_file(
                LARGE_FILES_PS1, "-Path", str(root), "-Top", "2", "-Json"
            )
            self.assertEqual(res_top2.returncode, 0, res_top2.stderr)
            top2 = json.loads(res_top2.stdout)
            self.assertEqual(len(top2), 2)
            self.assertEqual(
                [item["Path"] for item in top2],
                ["büyük rapor.bin", "alt klasör/orta dosya.txt"],
            )

            res_top1 = _run_ps_file(
                LARGE_FILES_PS1, "-Path", str(root), "-Top", "1", "-Json"
            )
            self.assertEqual(res_top1.returncode, 0, res_top1.stderr)
            top1 = json.loads(res_top1.stdout)
            self.assertIsInstance(top1, list)
            self.assertEqual(len(top1), 1)
            self.assertEqual(top1[0]["Path"], "büyük rapor.bin")

            cmd_pipe = (
                f"$rows = @(& '{LARGE_FILES_PS1}' -Path '{root}' -Top 2); "
                "if ($rows.Count -ne 2) { throw ('Expected 2 rows, got ' + $rows.Count) }; "
                "if (-not ($rows[0] -is [pscustomobject])) { throw 'Not a PSCustomObject' }; "
                "if (-not ($rows[0].SizeBytes -is [int64])) { throw 'SizeBytes is not int64' }; "
                "if (-not ($rows[0].SizeMB -is [double])) { throw 'SizeMB is not double' }; "
                "$rows | Select-Object SizeBytes, SizeMB | ConvertTo-Json -Compress"
            )
            res_pipe = _run_ps_command(cmd_pipe)
            self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
            piped = json.loads(res_pipe.stdout)
            self.assertEqual(
                piped,
                [
                    {"SizeBytes": 1_572_864, "SizeMB": 1.5},
                    {"SizeBytes": 524_288, "SizeMB": 0.5},
                ],
            )

    def test_net_diagnose_validation_dry_run_and_help(self) -> None:
        res_help = _run_ps_command(
            f"(Get-Help '{NET_DIAGNOSE_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("net-diagnose.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = _run_ps_file(NET_DIAGNOSE_PS1, "-DryRun")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_whatif = _run_ps_file(NET_DIAGNOSE_PS1, "-WhatIf")
        self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_whatif.stdout)

        bad_cases = [
            (("-Json", "-DryRun"), "Use either -Json or -DryRun."),
            (("-Json", "-WhatIf"), "Use either -Json or -DryRun."),
            (("-Port", "0"), "-Port must be between 1 and 65535"),
            (("-Port", "70000"), "-Port must be between 1 and 65535"),
            (("-TimeoutSec", "0"), "-TimeoutSec must be between 1 and 60"),
            (("-TimeoutSec", "61"), "-TimeoutSec must be between 1 and 60"),
            (("-TargetHost", "-bad"), "invalid -TargetHost value"),
            (("-TargetHost", "   "), "invalid -TargetHost value"),
            (("-TargetHost", "bad host"), "invalid -TargetHost value"),
        ]
        for args, expected_err in bad_cases:
            with self.subTest(args=args):
                res = _run_ps_file(NET_DIAGNOSE_PS1, *args)
                self.assertEqual(
                    res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                )
                self.assertIn(expected_err, res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_net_diagnose_localhost_closed_port_and_invalid_dns(self) -> None:
        proc, port = _start_ephemeral_server()
        try:
            res_ok = _run_ps_file(
                NET_DIAGNOSE_PS1,
                "-TargetHost",
                "127.0.0.1",
                "-Port",
                str(port),
                "-Scheme",
                "http",
                "-TimeoutSec",
                "3",
                "-Json",
            )
            self.assertEqual(res_ok.returncode, 0, f"stdout={res_ok.stdout!r} stderr={res_ok.stderr!r}")
            data = json.loads(res_ok.stdout)
            self.assertEqual(data["Target"], "127.0.0.1")
            self.assertEqual(data["Port"], port)
            self.assertEqual(data["Scheme"], "http")
            self.assertEqual(data["Status"], "ok")
            self.assertIsNone(data["FailedLayer"])
            self.assertTrue(data["Summary"])
            steps = data["Steps"]
            self.assertEqual(len(steps), 5)
            self.assertEqual(
                [s["Name"] for s in steps],
                ["Interface", "Gateway", "DNS", "TCP", "HTTP"],
            )
            for idx, step in enumerate(steps, 1):
                self.assertEqual(step["Layer"], idx)
                self.assertIsInstance(step["DurationMs"], int)
                self.assertGreaterEqual(step["DurationMs"], 0)
            self.assertEqual(steps[0]["Status"], "ok")
            self.assertIn(steps[1]["Status"], {"ok", "warn", "skip"})
            self.assertEqual(steps[2]["Status"], "ok")
            self.assertEqual(steps[3]["Status"], "ok")
            self.assertEqual(steps[4]["Status"], "ok")
            self.assertIn("HTTP 200", steps[4]["Detail"])

            res_text = _run_ps_file(
                NET_DIAGNOSE_PS1,
                "-TargetHost",
                "127.0.0.1",
                "-Port",
                str(port),
                "-Scheme",
                "http",
                "-TimeoutSec",
                "3",
            )
            self.assertEqual(res_text.returncode, 0, res_text.stderr)
            lines = [ln for ln in res_text.stdout.splitlines() if ln.strip()]
            self.assertEqual(len(lines), 6)
            self.assertTrue(lines[-1].startswith("Summary:"))
        finally:
            _stop_process(proc)

        unused_port = _find_unused_port()
        res_closed = _run_ps_file(
            NET_DIAGNOSE_PS1,
            "-TargetHost",
            "127.0.0.1",
            "-Port",
            str(unused_port),
            "-Scheme",
            "http",
            "-TimeoutSec",
            "2",
            "-Json",
        )
        self.assertEqual(res_closed.returncode, 1, f"stdout={res_closed.stdout!r} stderr={res_closed.stderr!r}")
        closed = json.loads(res_closed.stdout)
        self.assertEqual(closed["Status"], "fail")
        self.assertEqual(closed["FailedLayer"], "TCP")
        self.assertEqual(closed["Steps"][3]["Status"], "fail")
        self.assertEqual(closed["Steps"][4]["Status"], "skip")

        res_dns = _run_ps_file(
            NET_DIAGNOSE_PS1,
            "-TargetHost",
            "yok.invalid",
            "-Port",
            "443",
            "-Scheme",
            "https",
            "-TimeoutSec",
            "2",
            "-Json",
        )
        self.assertEqual(res_dns.returncode, 1, f"stdout={res_dns.stdout!r} stderr={res_dns.stderr!r}")
        dns_data = json.loads(res_dns.stdout)
        self.assertEqual(dns_data["Status"], "fail")
        self.assertEqual(dns_data["FailedLayer"], "DNS")
        self.assertEqual(dns_data["Steps"][2]["Status"], "fail")
        self.assertEqual(dns_data["Steps"][3]["Status"], "skip")
        self.assertEqual(dns_data["Steps"][4]["Status"], "skip")

    def test_verified_backup_validation_help_and_safety(self) -> None:
        res_help = _run_ps_command(
            f"(Get-Help '{VERIFIED_BACKUP_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("verified-backup.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "kaynak klasor"
            nested_dest = src / "alt"
            nested_dest.mkdir(parents=True)
            dest = Path(tmp) / "hedef klasor"
            dest.mkdir()
            fake_archive = Path(tmp) / "mevcut.zip"
            fake_archive.write_bytes(b"not a zip")

            cases = [
                (("-Destination", str(dest)), "-Source is required"),
                (("-Source", str(src)), "-Destination is required"),
                (
                    ("-Source", str(Path(tmp) / "yok"), "-Destination", str(dest)),
                    "source directory not found",
                ),
                (
                    ("-Source", str(src), "-Destination", str(Path(tmp) / "yok")),
                    "destination directory not found",
                ),
                (
                    ("-Source", str(src), "-Destination", str(src)),
                    "equal to or inside source directory",
                ),
                (
                    ("-Source", str(src), "-Destination", str(nested_dest)),
                    "equal to or inside source directory",
                ),
                (
                    ("-Source", str(src), "-Destination", str(dest), "-Name", ""),
                    "-Name cannot be empty",
                ),
                (
                    ("-Source", str(src), "-Destination", str(dest), "-Name", "../escape.zip"),
                    "invalid archive -Name",
                ),
                (
                    ("-Source", str(src), "-Destination", str(dest), "-Name", r"sub\bad.zip"),
                    "invalid archive -Name",
                ),
                (
                    ("-Source", str(src), "-Destination", str(dest), "-Name", "a..b.zip"),
                    "invalid archive -Name",
                ),
                (
                    ("-Source", str(src), "-Destination", str(dest), "-Json", "-DryRun"),
                    "Use either -Json or -DryRun.",
                ),
                (
                    ("-Source", str(src), "-Destination", str(dest), "-Json", "-WhatIf"),
                    "Use either -Json or -DryRun.",
                ),
                (
                    (
                        "-Source",
                        str(src),
                        "-Destination",
                        str(dest),
                        "-VerifyOnly",
                        str(fake_archive),
                    ),
                    "-VerifyOnly cannot be combined",
                ),
                (
                    (
                        "-Source",
                        str(src),
                        "-Name",
                        "x.zip",
                        "-VerifyOnly",
                        str(fake_archive),
                    ),
                    "-VerifyOnly cannot be combined",
                ),
            ]
            for args, expected_err in cases:
                with self.subTest(args=args):
                    res = _run_ps_file(VERIFIED_BACKUP_PS1, *args)
                    self.assertEqual(
                        res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                    )
                    self.assertIn(expected_err, res.stderr)
                    self.assertEqual(res.stdout.strip(), "")

    def test_verified_backup_lifecycle_turkish_overwrite_corruption_and_cleanup(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "proje kaynak"
            nested = src / "belgeler"
            nested.mkdir(parents=True)
            f_tr = nested / "rapor örneği.txt"
            f_note = src / "notlar.txt"
            f_tr.write_text("Türkçe içerik ve boşluklu yol\n", encoding="utf-8")
            f_note.write_text("kısa not\n", encoding="utf-8")

            dest = Path(tmp) / "yedekler"
            dest.mkdir()
            isolated_tmp = Path(tmp) / "iso_temp"
            isolated_tmp.mkdir()
            env = dict(os.environ)
            env["TEMP"] = str(isolated_tmp)
            env["TMP"] = str(isolated_tmp)

            res_dry = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-Destination",
                str(dest),
                "-Name",
                "yedek-test.zip",
                "-DryRun",
                env=env,
            )
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: would back up 2 file(s)", res_dry.stdout)
            self.assertEqual(list(dest.iterdir()), [])
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            res_whatif = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-Destination",
                str(dest),
                "-Name",
                "yedek-test.zip",
                "-WhatIf",
                env=env,
            )
            self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
            self.assertEqual(list(dest.iterdir()), [])

            res_ok = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-Destination",
                str(dest),
                "-Name",
                "yedek-test.zip",
                "-Json",
                env=env,
            )
            self.assertEqual(res_ok.returncode, 0, f"stdout={res_ok.stdout!r} stderr={res_ok.stderr!r}")
            data = json.loads(res_ok.stdout)
            self.assertEqual(data["FileCount"], 2)
            self.assertGreater(data["SizeBytes"], 0)
            self.assertTrue(data["Verified"])
            self.assertEqual(data["Status"], "verified")
            archive_path = Path(data["Archive"])
            self.assertTrue(archive_path.is_file())
            self.assertEqual([p.name for p in dest.iterdir()], ["yedek-test.zip"])
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # Re-running with same archive name refuses overwrite and preserves original.
            orig_bytes = archive_path.read_bytes()
            res_dup = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-Destination",
                str(dest),
                "-Name",
                "yedek-test.zip",
                env=env,
            )
            self.assertEqual(res_dup.returncode, 2, res_dup.stderr)
            self.assertIn("already exists", res_dup.stderr)
            self.assertEqual(archive_path.read_bytes(), orig_bytes)

            # Default dated archive creates a second file without deleting the first.
            cmd_pipe = (
                f"$r = & '{VERIFIED_BACKUP_PS1}' -Source '{src}' -Destination '{dest}'; "
                "if (-not ($r -is [pscustomobject])) { throw 'Not a PSCustomObject' }; "
                "$r | Select-Object FileCount, Verified, Status | ConvertTo-Json -Compress"
            )
            res_pipe = _run_ps_command(cmd_pipe)
            self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
            pipe_data = json.loads(res_pipe.stdout)
            self.assertEqual(pipe_data, {"FileCount": 2, "Verified": True, "Status": "verified"})
            self.assertEqual(len(list(dest.glob("*.zip"))), 2)

            # VerifyOnly on intact archive succeeds and cleans temp dir.
            res_v_ok = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-VerifyOnly",
                str(archive_path),
                "-Json",
                env=env,
            )
            self.assertEqual(res_v_ok.returncode, 0, res_v_ok.stderr)
            self.assertTrue(json.loads(res_v_ok.stdout)["Verified"])
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # Corrupted archive (truncated bytes) fails with exit 1 and leaks zero temp dirs.
            corrupt_path = Path(tmp) / "bozuk.zip"
            corrupt_path.write_bytes(orig_bytes[: max(10, len(orig_bytes) // 2)])
            res_corrupt = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-VerifyOnly",
                str(corrupt_path),
                env=env,
            )
            self.assertEqual(res_corrupt.returncode, 1, f"stdout={res_corrupt.stdout!r} stderr={res_corrupt.stderr!r}")
            self.assertTrue(res_corrupt.stderr.strip())
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # Valid archive vs modified source file fails with exit 1, reports failure JSON, leaks zero temp dirs.
            f_tr.write_text("değiştirilmiş içerik\n", encoding="utf-8")
            res_mismatch = _run_ps_file(
                VERIFIED_BACKUP_PS1,
                "-Source",
                str(src),
                "-VerifyOnly",
                str(archive_path),
                "-Json",
                env=env,
            )
            self.assertEqual(res_mismatch.returncode, 1, f"stdout={res_mismatch.stdout!r} stderr={res_mismatch.stderr!r}")
            self.assertIn("hash mismatch", res_mismatch.stderr)
            mismatch_json = json.loads(res_mismatch.stdout)
            self.assertFalse(mismatch_json["Verified"])
            self.assertEqual(mismatch_json["Status"], "failed")
            self.assertEqual(list(isolated_tmp.iterdir()), [])

    def test_ssh_audit_help_dry_run_and_validation(self) -> None:
        res_help = _run_ps_command(
            f"(Get-Help '{SSH_AUDIT_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("ssh-audit.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = _run_ps_file(SSH_AUDIT_PS1, "-DryRun")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_whatif = _run_ps_file(SSH_AUDIT_PS1, "-WhatIf")
        self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_whatif.stdout)

        bad_cases = [
            (("-Json", "-DryRun"), "Use either -Json or -DryRun."),
            (("-Json", "-WhatIf"), "Use either -Json or -DryRun."),
            (("-SshDir", "   "), "-SshDir cannot be empty."),
            (("-ConfigPath", "   "), "-ConfigPath cannot be empty."),
        ]
        for args, expected_err in bad_cases:
            with self.subTest(args=args):
                res = _run_ps_file(SSH_AUDIT_PS1, *args)
                self.assertEqual(
                    res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                )
                self.assertIn(expected_err, res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_ssh_audit_hardened_weak_missing_unchecked_and_no_secret_leak(self) -> None:
        secret_sentinel = "SECRET_SENTINEL_DO_NOT_PRINT"
        fake_key_body = (
            "-----BEGIN OPENSSH PRIVATE KEY-----\n"
            f"{secret_sentinel}\n"
            "-----END OPENSSH PRIVATE KEY-----\n"
        )

        # Resolve current user SID for locale-independent icacls calls.
        sid_res = _run_ps_command(
            "[System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value"
        )
        self.assertEqual(sid_res.returncode, 0, sid_res.stderr)
        user_sid = sid_res.stdout.strip()
        self.assertTrue(user_sid.startswith("S-1-"))

        with tempfile.TemporaryDirectory() as tmp:
            ssh_dir = Path(tmp) / "dot_ssh"
            ssh_dir.mkdir()
            priv_key = ssh_dir / "id_ed25519"
            priv_key.write_text(fake_key_body, encoding="utf-8")
            (ssh_dir / "id_ed25519.pub").write_text("ssh-ed25519 AAAAC3Nza test\n", encoding="utf-8")
            (ssh_dir / "config").write_text("Host demo\n  HostName 127.0.0.1\n", encoding="utf-8")

            # Tighten ACL on fake private key to current user only (removes all other ACEs).
            tighten_cmd = (
                f"$p = '{priv_key}'; "
                "$sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User; "
                "$acl = Get-Acl -LiteralPath $p; "
                "$acl.SetAccessRuleProtection($true, $false); "
                "foreach ($r in @($acl.Access)) { [void]$acl.RemoveAccessRuleSpecific($r) }; "
                "$rule = New-Object System.Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', 'Allow'); "
                "$acl.AddAccessRule($rule); "
                "Set-Acl -LiteralPath $p -AclObject $acl"
            )
            res_tighten = _run_ps_command(tighten_cmd)
            self.assertEqual(res_tighten.returncode, 0, res_tighten.stderr)

            hardened_cfg = Path(tmp) / "sshd_config_hardened"
            hardened_text = (
                "# Hardened test sshd_config\n"
                "PasswordAuthentication no\n"
                "PermitRootLogin no\n"
                "PubkeyAuthentication yes\n"
                "PasswordAuthentication yes\n"
                "Match User fallback\n"
                "  PermitRootLogin yes\n"
            )
            hardened_cfg.write_text(hardened_text, encoding="utf-8")

            res_ok = _run_ps_file(
                SSH_AUDIT_PS1,
                "-SshDir",
                str(ssh_dir),
                "-ConfigPath",
                str(hardened_cfg),
                "-Json",
            )
            self.assertEqual(res_ok.returncode, 0, f"stdout={res_ok.stdout!r} stderr={res_ok.stderr!r}")
            self.assertNotIn(secret_sentinel, res_ok.stdout)
            self.assertNotIn(secret_sentinel, res_ok.stderr)
            ok_data = json.loads(res_ok.stdout)
            self.assertEqual(ok_data["Status"], "ok")
            self.assertEqual(ok_data["WarnCount"], 0)
            self.assertEqual(ok_data["UncheckedCount"], 0)
            by_check = {f["Check"]: f for f in ok_data["Findings"]}
            self.assertEqual(by_check["PasswordAuthentication"]["Status"], "ok")
            self.assertEqual(by_check["PermitRootLogin"]["Status"], "ok")
            self.assertEqual(by_check["PubkeyAuthentication"]["Status"], "ok")
            self.assertEqual(by_check["Key:id_ed25519"]["Status"], "ok")

            # Default output is pipeline-composable PSCustomObject rows.
            cmd_pipe = (
                f"$rows = @(& '{SSH_AUDIT_PS1}' -SshDir '{ssh_dir}' -ConfigPath '{hardened_cfg}'); "
                "if ($rows.Count -lt 4) { throw ('Expected >= 4 findings, got ' + $rows.Count) }; "
                "if (-not ($rows[0] -is [pscustomobject])) { throw 'Not a PSCustomObject' }; "
                "$rows[0] | Select-Object Scope, Check, Status, Detail | ConvertTo-Json -Compress"
            )
            res_pipe = _run_ps_command(cmd_pipe)
            self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
            self.assertNotIn(secret_sentinel, res_pipe.stdout)
            first_row = json.loads(res_pipe.stdout)
            self.assertEqual(set(first_row.keys()), {"Scope", "Check", "Status", "Detail"})

            # Default view must reach the screen; exit used to discard the buffered table.
            res_view = _run_ps_file(SSH_AUDIT_PS1, "-SshDir", str(ssh_dir), "-ConfigPath", str(hardened_cfg))
            self.assertEqual(res_view.returncode, 0, res_view.stderr)
            self.assertIn("PermitRootLogin", res_view.stdout)

            # Weak config + loose key ACL (grant BUILTIN\Users read via well-known SID).
            weak_cfg = Path(tmp) / "sshd_config_weak"
            weak_cfg.write_text(
                "PasswordAuthentication yes\n"
                "PermitRootLogin yes\n"
                "PubkeyAuthentication no\n",
                encoding="utf-8",
            )
            subprocess.run(
                ["icacls", str(priv_key), "/grant", "*S-1-5-32-545:(R)"],
                check=True,
                capture_output=True,
                text=True,
            )
            res_warn = _run_ps_file(
                SSH_AUDIT_PS1,
                "-SshDir",
                str(ssh_dir),
                "-ConfigPath",
                str(weak_cfg),
                "-Json",
            )
            self.assertEqual(res_warn.returncode, 1, f"stdout={res_warn.stdout!r} stderr={res_warn.stderr!r}")
            self.assertNotIn(secret_sentinel, res_warn.stdout)
            self.assertNotIn(secret_sentinel, res_warn.stderr)
            warn_data = json.loads(res_warn.stdout)
            self.assertEqual(warn_data["Status"], "warn")
            self.assertGreaterEqual(warn_data["WarnCount"], 4)
            warn_by_check = {f["Check"]: f for f in warn_data["Findings"]}
            self.assertEqual(warn_by_check["PasswordAuthentication"]["Status"], "warn")
            self.assertEqual(warn_by_check["PermitRootLogin"]["Status"], "warn")
            self.assertEqual(warn_by_check["PubkeyAuthentication"]["Status"], "warn")
            self.assertEqual(warn_by_check["Key:id_ed25519"]["Status"], "warn")

            # Read-only guarantee: config and private key were never altered.
            self.assertEqual(hardened_cfg.read_text(encoding="utf-8"), hardened_text)
            self.assertEqual(priv_key.read_text(encoding="utf-8"), fake_key_body)

            # Missing server config + missing .ssh directory is NOT an error (exit 0).
            res_missing = _run_ps_file(
                SSH_AUDIT_PS1,
                "-SshDir",
                str(Path(tmp) / "missing_ssh"),
                "-ConfigPath",
                str(Path(tmp) / "missing_sshd_config"),
                "-Json",
            )
            self.assertEqual(res_missing.returncode, 0, res_missing.stderr)
            missing_data = json.loads(res_missing.stdout)
            self.assertEqual(missing_data["Status"], "ok")
            self.assertEqual(missing_data["WarnCount"], 0)
            self.assertTrue(all(f["Status"] == "info" for f in missing_data["Findings"]))

            # Unreadable config must be reported as 'unchecked', NEVER 'ok'.
            unreadable_cfg = Path(tmp) / "sshd_config_denied"
            unreadable_cfg.write_text("PasswordAuthentication no\n", encoding="utf-8")
            subprocess.run(
                ["icacls", str(unreadable_cfg), "/deny", f"*{user_sid}:(R)"],
                check=True,
                capture_output=True,
                text=True,
            )
            try:
                res_un = _run_ps_file(
                    SSH_AUDIT_PS1,
                    "-SshDir",
                    str(Path(tmp) / "missing_ssh"),
                    "-ConfigPath",
                    str(unreadable_cfg),
                    "-Json",
                )
                self.assertEqual(res_un.returncode, 0, res_un.stderr)
                un_data = json.loads(res_un.stdout)
                self.assertGreaterEqual(un_data["UncheckedCount"], 3)
                server_statuses = [
                    f["Status"] for f in un_data["Findings"] if f["Scope"] == "Server"
                ]
                self.assertTrue(all(s == "unchecked" for s in server_statuses))
            finally:
                subprocess.run(
                    ["icacls", str(unreadable_cfg), "/remove:d", f"*{user_sid}"],
                    capture_output=True,
                    text=True,
                )

    def test_hardware_report_help_dry_run_and_validation(self) -> None:
        res_help = _run_ps_command(
            f"(Get-Help '{HARDWARE_REPORT_PS1}' -Full | Out-String)"
        )
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("hardware-report.md", res_help.stdout)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = _run_ps_file(HARDWARE_REPORT_PS1, "-DryRun")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_whatif = _run_ps_file(HARDWARE_REPORT_PS1, "-WhatIf")
        self.assertEqual(res_whatif.returncode, 0, res_whatif.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_whatif.stdout)

        for args in (("-Json", "-DryRun"), ("-Json", "-WhatIf")):
            with self.subTest(args=args):
                res = _run_ps_file(HARDWARE_REPORT_PS1, *args)
                self.assertEqual(
                    res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                )
                self.assertIn("Use either -Json or -DryRun.", res.stderr)
                self.assertEqual(res.stdout.strip(), "")

        res_bad = _run_ps_file(HARDWARE_REPORT_PS1, "-Bogus")
        self.assertNotEqual(res_bad.returncode, 0)
        self.assertEqual(res_bad.stdout.strip(), "")

    def test_hardware_report_live_json_pipeline_and_privacy(self) -> None:
        res_json = _run_ps_file(HARDWARE_REPORT_PS1, "-Json")
        self.assertEqual(
            res_json.returncode,
            0,
            f"stdout={res_json.stdout!r} stderr={res_json.stderr!r}",
        )
        data = json.loads(res_json.stdout)
        expected_sections = {
            "Virtualization",
            "CPU",
            "Memory",
            "Disks",
            "GPUs",
            "Motherboard",
            "UEFI",
        }
        self.assertEqual(set(data.keys()), expected_sections)
        self.assertEqual(
            set(data["Virtualization"].keys()), {"IsVirtual", "Environment"}
        )
        self.assertEqual(
            set(data["CPU"].keys()),
            {"Name", "Cores", "LogicalProcessors", "MaxClockMHz"},
        )
        self.assertEqual(
            set(data["Memory"].keys()),
            {"TotalGB", "SlotsUsed", "SlotsTotal", "MaxCapacityGB", "Modules"},
        )
        self.assertIsInstance(data["Memory"]["Modules"], list)
        for mod in data["Memory"]["Modules"]:
            self.assertEqual(
                set(mod.keys()), {"CapacityGB", "SpeedMHz", "FormFactor"}
            )
        if data["Disks"] != "unchecked":
            self.assertIsInstance(data["Disks"], list)
            for disk in data["Disks"]:
                self.assertEqual(
                    set(disk.keys()),
                    {"Model", "MediaType", "SizeGB", "InterfaceType"},
                )
        if data["GPUs"] != "unchecked":
            self.assertIsInstance(data["GPUs"], list)
            for gpu in data["GPUs"]:
                self.assertEqual(
                    set(gpu.keys()), {"Name", "DriverVersion", "VRAM_GB"}
                )
        self.assertEqual(
            set(data["Motherboard"].keys()), {"Manufacturer", "Product"}
        )
        self.assertEqual(
            set(data["UEFI"].keys()), {"Vendor", "Version", "ReleaseDate"}
        )

        # Text & pipeline mode checks.
        res_text = _run_ps_file(HARDWARE_REPORT_PS1)
        self.assertEqual(res_text.returncode, 0, res_text.stderr)
        self.assertTrue(res_text.stdout.strip())
        self.assertNotIn("@{", res_text.stdout)
        self.assertNotIn("System.Object[]", res_text.stdout)

        cmd_pipe = (
            f"$r = & '{HARDWARE_REPORT_PS1}'; "
            "if (-not ($r -is [pscustomobject])) { throw 'Not PSCustomObject' }; "
            "$r | Select-Object Virtualization, CPU, UEFI | ConvertTo-Json -Compress -Depth 3"
        )
        res_pipe = _run_ps_command(cmd_pipe)
        self.assertEqual(res_pipe.returncode, 0, res_pipe.stderr)
        pipe_obj = json.loads(res_pipe.stdout)
        self.assertEqual(set(pipe_obj.keys()), {"Virtualization", "CPU", "UEFI"})

        # Privacy assertion: zero PII / identifiers in stdout or JSON.
        sensitive_tokens: list[str] = []
        for candidate in (
            os.environ.get("COMPUTERNAME", ""),
            socket.gethostname(),
            getpass.getuser(),
        ):
            tok = candidate.strip()
            if len(tok) >= 4:
                sensitive_tokens.append(tok)

        serial_probe = _run_ps_command(
            "$s = @(); "
            "try { $s += (Get-CimInstance Win32_BIOS -ErrorAction Stop).SerialNumber } catch {}; "
            "try { $s += (Get-CimInstance Win32_BaseBoard -ErrorAction Stop).SerialNumber } catch {}; "
            "$s | Where-Object { $_ } | ForEach-Object { $_.ToString().Trim() }"
        )
        generic_placeholders = {
            "none",
            "default string",
            "to be filled by o.e.m.",
            "not specified",
            "system serial number",
            "chassis serial number",
            "00000000",
        }
        if serial_probe.returncode == 0:
            for line in serial_probe.stdout.splitlines():
                val = line.strip()
                if len(val) >= 4 and val.lower() not in generic_placeholders:
                    sensitive_tokens.append(val)

        combined_lower = (res_json.stdout + "\n" + res_text.stdout).lower()
        for secret in sensitive_tokens:
            self.assertNotIn(
                secret.lower(),
                combined_lower,
                f"Sensitive identifier leaked into hardware-report.ps1 output: {secret!r}",
            )


@unittest.skipIf(sys.platform == "win32", "POSIX/Linux Bash tests")
class TestPosixScripts(unittest.TestCase):
    """Live POSIX/Linux Bash tests for scripts and mocked edge cases."""

    def _run_sh(
        self,
        script: Path,
        *args: str,
        env: dict[str, str] | None = None,
    ) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [str(script), *args],
            cwd=REPO_ROOT,
            env=env,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=30,
        )

    def test_bash_syntax_all_sh(self) -> None:
        for path in _git_ls_files("*.sh"):
            with self.subTest(path=str(path)):
                res = subprocess.run(
                    ["bash", "-n", str(path)],
                    capture_output=True,
                    text=True,
                    timeout=10,
                )
                self.assertEqual(res.returncode, 0, res.stderr)

    def test_open_ports_help_and_flag_validation(self) -> None:
        res_help = self._run_sh(OPEN_PORTS_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        bad_cases = [
            (("--port", ""), "invalid port"),
            (("--port", "0"), "invalid port"),
            (("--port", "65536"), "invalid port"),
            (("--port", "abc"), "invalid port"),
            (("--close",), "--close requires --port"),
            (("--port", "8080", "--close", "--json"), "use either --close or --json"),
            (("--dry-run",), "--dry-run requires --close"),
            (("--yes",), "--yes requires --close"),
            (("--port", "8080", "--close", "--dry-run", "--yes"), "use either --dry-run or --yes"),
            (("--", "extra"), "unexpected positional argument"),
            (("--bogus",), "unknown argument"),
        ]
        for args, expected in bad_cases:
            with self.subTest(args=args):
                res = self._run_sh(OPEN_PORTS_SH, *args)
                self.assertEqual(res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}")
                self.assertIn(expected, res.stderr)

    def test_open_ports_live_ephemeral_server_lifecycle(self) -> None:
        proc, port = _start_ephemeral_server()
        try:
            res_all = self._run_sh(OPEN_PORTS_SH, "--json")
            self.assertEqual(res_all.returncode, 0, res_all.stderr)
            self.assertIsInstance(json.loads(res_all.stdout), list)

            res_port = self._run_sh(OPEN_PORTS_SH, "--port", str(port))
            self.assertEqual(res_port.returncode, 0, res_port.stderr)
            self.assertIn(str(port), res_port.stdout)
            self.assertIn(str(proc.pid), res_port.stdout)

            res_json = self._run_sh(OPEN_PORTS_SH, "--port", str(port), "--json")
            self.assertEqual(res_json.returncode, 0, res_json.stderr)
            items = json.loads(res_json.stdout)
            self.assertEqual(len(items), 1)
            self.assertEqual(items[0]["port"], port)
            self.assertEqual(items[0]["address"], "127.0.0.1")
            self.assertEqual(items[0]["pid"], proc.pid)
            self.assertTrue(items[0]["process"])

            res_dry = self._run_sh(OPEN_PORTS_SH, "--port", str(port), "--close", "--dry-run")
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: would stop", res_dry.stdout)
            self.assertIsNone(proc.poll())

            res_close = self._run_sh(OPEN_PORTS_SH, "--port", str(port), "--close", "--yes")
            self.assertEqual(res_close.returncode, 0, res_close.stderr)
            self.assertIn("Sent TERM", res_close.stdout)
            proc.wait(timeout=10)

            res_after = self._run_sh(OPEN_PORTS_SH, "--port", str(port))
            self.assertEqual(res_after.returncode, 0, res_after.stderr)
            self.assertIn("No listening TCP port found.", res_after.stdout)

            res_after_json = self._run_sh(OPEN_PORTS_SH, "--port", str(port), "--json")
            self.assertEqual(res_after_json.returncode, 0, res_after_json.stderr)
            self.assertEqual(json.loads(res_after_json.stdout), [])
        finally:
            _stop_process(proc)

    def test_open_ports_mock_ss_edge_cases(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            mock_ss = Path(tmp) / "ss"
            mock_ss.write_text(
                "#!/usr/bin/env bash\n"
                'printf \'LISTEN 0 128 127.0.0.1:8080 0.0.0.0:* users:(("quo"te",pid=101,fd=3),("x"systemd",pid=102,fd=4))\\n\'\n'
                'printf \'LISTEN 0 128 127.0.0.1:8081 0.0.0.0:* users:(("evil\\tproc\\001",pid=103,fd=5))\\n\'\n'
                'printf \'LISTEN 0 128 [::]:443 [::]:* users:(("nginx",pid=104,fd=6))\\n\'\n'
                'printf \'LISTEN 0 128 0.0.0.0:22 0.0.0.0:*\\n\'\n',
                encoding="utf-8",
                newline="\n",
            )
            mock_ss.chmod(mock_ss.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
            env = dict(os.environ)
            env["PATH"] = f"{tmp}:{env.get('PATH', '')}"

            res = self._run_sh(OPEN_PORTS_SH, "--json", env=env)
            self.assertEqual(res.returncode, 0, res.stderr)
            data = json.loads(res.stdout)
            by_key = {(row["port"], row["pid"]): row for row in data}

            self.assertEqual(by_key[(8080, 101)]["process"], 'quo"te')
            self.assertEqual(by_key[(8080, 102)]["process"], 'x"systemd')
            self.assertEqual(by_key[(8081, 103)]["process"], "evil\tproc\x01")
            self.assertEqual(by_key[(443, 104)]["address"], "::")
            self.assertEqual(by_key[(443, 104)]["process"], "nginx")
            self.assertIsNone(by_key[(22, None)]["pid"])
            self.assertIsNone(by_key[(22, None)]["process"])

            res_unknown = self._run_sh(OPEN_PORTS_SH, "--port", "22", "--close", "--yes", env=env)
            self.assertEqual(res_unknown.returncode, 1, res_unknown.stderr)
            self.assertIn("Refused:", res_unknown.stderr)

            res_spoof = self._run_sh(OPEN_PORTS_SH, "--port", "8080", "--close", "--dry-run", env=env)
            self.assertEqual(res_spoof.returncode, 0, res_spoof.stderr)
            self.assertIn('Dry-Run: would stop x"systemd (PID 102)', res_spoof.stdout)

    def test_system_health_help_dryrun_json_and_conflicts(self) -> None:
        res_help = self._run_sh(SYSTEM_HEALTH_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = self._run_sh(SYSTEM_HEALTH_SH, "--dry-run")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        res_json = self._run_sh(SYSTEM_HEALTH_SH, "--json")
        self.assertEqual(res_json.returncode, 0, res_json.stderr)
        data = json.loads(res_json.stdout)
        self.assertEqual(set(data.keys()), {"timestamp", "os", "root_free"})
        self.assertTrue(data["root_free"])

        res_conflict = self._run_sh(SYSTEM_HEALTH_SH, "--json", "--dry-run")
        self.assertEqual(res_conflict.returncode, 2, res_conflict.stderr)
        self.assertIn("use either --json or --dry-run", res_conflict.stderr)

    def test_system_health_mock_df_lvm_wrap(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            mock_df = Path(tmp) / "df"
            mock_df.write_text(
                "#!/usr/bin/env bash\n"
                'if [[ "$*" == *-P* ]]; then\n'
                '  printf "Filesystem 1024-blocks Used Available Capacity Mounted on\\n"\n'
                '  printf "/dev/mapper/vg-root 100G 28G 72G 28%% /\\n"\n'
                "else\n"
                '  printf "Filesystem Size Used Avail Use%% Mounted on\\n"\n'
                '  printf "/dev/mapper/vg-root\\n 100G 28G 72G 28%% /\\n"\n'
                "fi\n",
                encoding="utf-8",
                newline="\n",
            )
            mock_df.chmod(mock_df.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
            env = dict(os.environ)
            env["PATH"] = f"{tmp}:{env.get('PATH', '')}"

            res = self._run_sh(SYSTEM_HEALTH_SH, "--json", env=env)
            self.assertEqual(res.returncode, 0, res.stderr)
            data = json.loads(res.stdout)
            self.assertEqual(data["root_free"], "72G")

    def test_admin_report_help_dryrun_live_and_conflicts(self) -> None:
        res_help = self._run_sh(ADMIN_REPORT_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = self._run_sh(ADMIN_REPORT_SH, "--dry-run")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        bad_cases = [
            (("--json", "--dry-run"), "use either --json or --dry-run"),
            (("--bogus",), "unknown argument"),
            (("--", "extra"), "unexpected positional argument"),
        ]
        for args, expected in bad_cases:
            with self.subTest(args=args):
                res = self._run_sh(ADMIN_REPORT_SH, *args)
                self.assertEqual(res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}")
                self.assertIn(expected, res.stderr)

        res_json = self._run_sh(ADMIN_REPORT_SH, "--json")
        self.assertEqual(res_json.returncode, 0, res_json.stderr)
        items = json.loads(res_json.stdout)
        self.assertIsInstance(items, list)
        names = {item["name"] for item in items}
        self.assertIn("root", names)
        for item in items:
            self.assertEqual(set(item.keys()), {"name", "type", "groups", "enabled"})
            self.assertIsInstance(item["enabled"], (bool, type(None)))

    def test_admin_report_mock_getent_and_passwd(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            mock_getent = Path(tmp) / "getent"
            mock_getent.write_text(
                "#!/usr/bin/env bash\n"
                'if [[ "${1:-}" == "passwd" ]]; then\n'
                '  printf "root:x:0:0:root:/root:/bin/bash\\n"\n'
                '  printf "ali:x:1000:1000:Ali:/home/ali:/bin/bash\\n"\n'
                '  printf "veli:x:1001:1001:Veli:/home/veli:/bin/bash\\n"\n'
                '  exit 0\n'
                "fi\n"
                'if [[ "${1:-}" == "group" ]]; then\n'
                '  case "${2:-}" in\n'
                '    sudo)  printf \'sudo:x:27:ali,quo"te\\\\t\\tuser\\n\' ;;\n'
                '    wheel) printf "wheel:x:10:ali\\n" ;;\n'
                '    admin) printf "admin:x:110:veli\\n" ;;\n'
                '    *) exit 2 ;;\n'
                "  esac\n"
                "  exit 0\n"
                "fi\n"
                "exit 2\n",
                encoding="utf-8",
                newline="\n",
            )
            mock_getent.chmod(mock_getent.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

            mock_passwd = Path(tmp) / "passwd"
            mock_passwd.write_text(
                "#!/usr/bin/env bash\n"
                'if [[ "${1:-}" == "-S" ]]; then\n'
                '  case "${2:-}" in\n'
                '    ali)  printf "ali P 2026-01-01 0 99999 7 -1\\n"; exit 0 ;;\n'
                '    veli) printf "veli L 2026-01-01 0 99999 7 -1\\n"; exit 0 ;;\n'
                '    root) exit 1 ;;\n'
                '    *)    printf "%s NP 2026-01-01 0 99999 7 -1\\n" "$2"; exit 0 ;;\n'
                "  esac\n"
                "fi\n"
                "exit 1\n",
                encoding="utf-8",
                newline="\n",
            )
            mock_passwd.chmod(mock_passwd.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

            env = dict(os.environ)
            env["PATH"] = f"{tmp}:{env.get('PATH', '')}"

            res_json = self._run_sh(ADMIN_REPORT_SH, "--json", env=env)
            self.assertEqual(res_json.returncode, 0, res_json.stderr)
            items = json.loads(res_json.stdout)
            self.assertEqual([row["name"] for row in items], sorted(row["name"] for row in items))
            by_name = {row["name"]: row for row in items}

            self.assertEqual(
                by_name["root"],
                {"name": "root", "type": "user", "groups": "uid0", "enabled": None},
            )
            self.assertEqual(
                by_name["ali"],
                {"name": "ali", "type": "user", "groups": "sudo,wheel", "enabled": True},
            )
            self.assertEqual(
                by_name["veli"],
                {"name": "veli", "type": "user", "groups": "admin", "enabled": False},
            )
            special_name = 'quo"te\\t\tuser'
            self.assertEqual(
                by_name[special_name],
                {"name": special_name, "type": "user", "groups": "sudo", "enabled": True},
            )

            res_table = self._run_sh(ADMIN_REPORT_SH, env=env)
            self.assertEqual(res_table.returncode, 0, res_table.stderr)
            self.assertIn("NAME", res_table.stdout)
            self.assertIn("sudo,wheel", res_table.stdout)
            self.assertIn("unknown", res_table.stdout)

    def test_folder_integrity_help_and_flag_validation(self) -> None:
        res_help = self._run_sh(FOLDER_INTEGRITY_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "hedef klasor"
            root.mkdir()
            manifest_ok = Path(tmp) / "ozet.sha256"
            manifest_inside = root / "ozet.sha256"

            bad_cases = [
                (("--path", str(root), "--manifest", str(manifest_ok)), "specify either --create or --verify"),
                (
                    ("--path", str(root), "--manifest", str(manifest_ok), "--create", "--verify"),
                    "use either --create or --verify",
                ),
                (
                    ("--path", str(root), "--manifest", str(manifest_ok), "--create", "--json", "--dry-run"),
                    "use either --json or --dry-run",
                ),
                (
                    ("--path", str(root), "--manifest", str(manifest_ok), "--verify", "--force"),
                    "--force is only valid",
                ),
                (("--manifest", str(manifest_ok), "--create"), "--path is required"),
                (("--path", str(root), "--create"), "--manifest is required"),
                (
                    ("--path", str(root), "--manifest", str(manifest_inside), "--create"),
                    "outside the target directory",
                ),
                (("--bogus",), "unknown argument"),
                (("--", "extra"), "unexpected positional argument"),
            ]
            for args, expected in bad_cases:
                with self.subTest(args=args):
                    res = self._run_sh(FOLDER_INTEGRITY_SH, *args)
                    self.assertEqual(
                        res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                    )
                    self.assertIn(expected, res.stderr)

    def test_folder_integrity_create_verify_diff_turkish_and_spaces(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "deneme klasor"
            root.mkdir()
            f_tr = root / "rapor örneği.txt"
            f_sp = root / "ikinci dosya.txt"
            f_del = root / "silinecek.txt"
            f_tr.write_text("ilk icerik\n", encoding="utf-8")
            f_sp.write_text("ikinci icerik\n", encoding="utf-8")
            f_del.write_text("silinecek icerik\n", encoding="utf-8")
            manifest = Path(tmp) / "manifest.sha256"

            res_dry = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--create",
                "--dry-run",
            )
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: would hash 3 file(s)", res_dry.stdout)
            self.assertFalse(manifest.exists())

            res_create = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--create",
                "--json",
            )
            self.assertEqual(res_create.returncode, 0, res_create.stderr)
            created = json.loads(res_create.stdout)
            self.assertEqual(created["mode"], "create")
            self.assertEqual(created["file_count"], 3)
            self.assertTrue(manifest.is_file())

            res_no_force = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--create",
            )
            self.assertEqual(res_no_force.returncode, 2, res_no_force.stderr)
            self.assertIn("--force", res_no_force.stderr)

            res_force = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--create",
                "--force",
                "--json",
            )
            self.assertEqual(res_force.returncode, 0, res_force.stderr)
            self.assertEqual(json.loads(res_force.stdout)["file_count"], 3)

            res_clean_json = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--verify",
                "--json",
            )
            self.assertEqual(res_clean_json.returncode, 0, res_clean_json.stderr)
            clean = json.loads(res_clean_json.stdout)
            self.assertEqual(clean["mode"], "verify")
            self.assertEqual(clean["status"], "ok")
            self.assertEqual(clean["modified"], [])
            self.assertEqual(clean["added"], [])
            self.assertEqual(clean["removed"], [])

            res_clean_text = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--verify",
            )
            self.assertEqual(res_clean_text.returncode, 0, res_clean_text.stderr)
            self.assertIn("OK: All 3 files match the manifest.", res_clean_text.stdout)

            # Mutate: modify 1, delete 1, add 1.
            f_tr.write_text("degisen icerik\n", encoding="utf-8")
            f_del.unlink()
            f_add = root / "yeni dosya ş.txt"
            f_add.write_text("eklenen icerik\n", encoding="utf-8")

            res_diff_json = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--verify",
                "--json",
            )
            self.assertEqual(res_diff_json.returncode, 1, res_diff_json.stderr)
            diff = json.loads(res_diff_json.stdout)
            self.assertEqual(diff["status"], "changed")
            self.assertEqual(diff["modified"], ["rapor örneği.txt"])
            self.assertEqual(diff["added"], ["yeni dosya ş.txt"])
            self.assertEqual(diff["removed"], ["silinecek.txt"])

            res_diff_table = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(manifest),
                "--verify",
            )
            self.assertEqual(res_diff_table.returncode, 1, res_diff_table.stderr)
            self.assertIn("STATUS", res_diff_table.stdout)
            self.assertIn("modified", res_diff_table.stdout)
            self.assertIn("added", res_diff_table.stdout)
            self.assertIn("removed", res_diff_table.stdout)

            bad_manifest = Path(tmp) / "bad.sha256"
            bad_manifest.write_text("not-a-sha256  foo.txt\n", encoding="utf-8")
            res_bad = self._run_sh(
                FOLDER_INTEGRITY_SH,
                "--path",
                str(root),
                "--manifest",
                str(bad_manifest),
                "--verify",
            )
            self.assertEqual(res_bad.returncode, 2, res_bad.stderr)
            self.assertIn("malformed manifest", res_bad.stderr)

    def test_large_files_help_validation_and_dry_run(self) -> None:
        res_help = self._run_sh(LARGE_FILES_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "deneme klasor"
            root.mkdir()
            not_a_dir = Path(tmp) / "dosya.txt"
            not_a_dir.write_text("merhaba\n", encoding="utf-8")

            res_dry = self._run_sh(LARGE_FILES_SH, "--path", str(root), "--dry-run")
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

            bad_cases = [
                (("--path", str(Path(tmp) / "olmayan")), "target directory not found"),
                (("--path", str(not_a_dir)), "target directory not found"),
                (("--path", str(root), "--top", "0"), "invalid --top value"),
                (("--path", str(root), "--top", "-5"), "invalid --top value"),
                (("--path", str(root), "--top", "abc"), "invalid --top value"),
                (("--path", str(root), "--json", "--dry-run"), "use either --json or --dry-run"),
                (("--bogus",), "unknown argument"),
                (("--", "extra"), "unexpected positional argument"),
            ]
            for args, expected in bad_cases:
                with self.subTest(args=args):
                    res = self._run_sh(LARGE_FILES_SH, *args)
                    self.assertEqual(
                        res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                    )
                    self.assertIn(expected, res.stderr)

    def test_large_files_ranking_turkish_spaces_empty_and_table(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            empty_dir = Path(tmp) / "bos klasor"
            empty_dir.mkdir()

            res_empty_json = self._run_sh(LARGE_FILES_SH, "--path", str(empty_dir), "--json")
            self.assertEqual(res_empty_json.returncode, 0, res_empty_json.stderr)
            self.assertEqual(json.loads(res_empty_json.stdout), [])

            res_empty_text = self._run_sh(LARGE_FILES_SH, "--path", str(empty_dir))
            self.assertEqual(res_empty_text.returncode, 0, res_empty_text.stderr)
            self.assertIn("No files found.", res_empty_text.stdout)

            root = Path(tmp) / "veri klasörü"
            sub = root / "alt klasör"
            sub.mkdir(parents=True)
            (root / "büyük rapor.bin").write_bytes(b"a" * 1_572_864)
            (sub / "orta dosya.txt").write_bytes(b"b" * 524_288)
            (root / "küçük.txt").write_bytes(b"c" * 4_096)
            (root / "b-esit.txt").write_bytes(b"d" * 4_096)
            (root / "a-esit.txt").write_bytes(b"e" * 4_096)

            res_all = self._run_sh(LARGE_FILES_SH, "--path", str(root), "--json")
            self.assertEqual(res_all.returncode, 0, res_all.stderr)
            items = json.loads(res_all.stdout)
            self.assertEqual(len(items), 5)
            self.assertEqual(
                [item["path"] for item in items],
                [
                    "büyük rapor.bin",
                    "alt klasör/orta dosya.txt",
                    "a-esit.txt",
                    "b-esit.txt",
                    "küçük.txt",
                ],
            )
            self.assertEqual(items[0]["size_bytes"], 1_572_864)
            self.assertEqual(items[0]["size_mb"], 1.5)
            self.assertEqual(items[1]["size_bytes"], 524_288)
            self.assertEqual(items[1]["size_mb"], 0.5)
            self.assertEqual(items[2]["size_bytes"], 4_096)
            self.assertEqual(items[2]["size_mb"], 0.0)

            res_top2 = self._run_sh(
                LARGE_FILES_SH, "--path", str(root), "--top", "2", "--json"
            )
            self.assertEqual(res_top2.returncode, 0, res_top2.stderr)
            top2 = json.loads(res_top2.stdout)
            self.assertEqual(len(top2), 2)
            self.assertEqual(
                [item["path"] for item in top2],
                ["büyük rapor.bin", "alt klasör/orta dosya.txt"],
            )

            res_top1 = self._run_sh(
                LARGE_FILES_SH, "--path", str(root), "--top", "1", "--json"
            )
            self.assertEqual(res_top1.returncode, 0, res_top1.stderr)
            top1 = json.loads(res_top1.stdout)
            self.assertIsInstance(top1, list)
            self.assertEqual(len(top1), 1)
            self.assertEqual(top1[0]["path"], "büyük rapor.bin")

            res_table = self._run_sh(LARGE_FILES_SH, "--path", str(root), "--top", "2")
            self.assertEqual(res_table.returncode, 0, res_table.stderr)
            self.assertIn("SIZE_BYTES", res_table.stdout)
            self.assertIn("SIZE_MB", res_table.stdout)
            self.assertIn("PATH", res_table.stdout)
            self.assertIn("büyük rapor.bin", res_table.stdout)
            self.assertIn("alt klasör/orta dosya.txt", res_table.stdout)

    def test_net_diagnose_help_validation_and_dry_run(self) -> None:
        res_help = self._run_sh(NET_DIAGNOSE_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = self._run_sh(NET_DIAGNOSE_SH, "--dry-run")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        bad_cases = [
            (("--json", "--dry-run"), "use either --json or --dry-run"),
            (("--port", "0"), "invalid --port value"),
            (("--port", "70000"), "invalid --port value"),
            (("--port", "abc"), "invalid --port value"),
            (("--timeout", "0"), "invalid --timeout value"),
            (("--timeout", "61"), "invalid --timeout value"),
            (("--timeout", "abc"), "invalid --timeout value"),
            (("--scheme", "ftp"), "invalid --scheme value"),
            (("--host", "-bad"), "invalid --host value"),
            (("--host", ""), "invalid --host value"),
            (("--host", "bad host"), "invalid --host value"),
            (("--bogus",), "unknown argument"),
            (("--", "extra"), "unexpected positional argument"),
        ]
        for args, expected in bad_cases:
            with self.subTest(args=args):
                res = self._run_sh(NET_DIAGNOSE_SH, *args)
                self.assertEqual(
                    res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                )
                self.assertIn(expected, res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_net_diagnose_localhost_closed_port_and_invalid_dns(self) -> None:
        proc, port = _start_ephemeral_server()
        try:
            res_ok = self._run_sh(
                NET_DIAGNOSE_SH,
                "--host",
                "127.0.0.1",
                "--port",
                str(port),
                "--scheme",
                "http",
                "--timeout",
                "3",
                "--json",
            )
            self.assertEqual(res_ok.returncode, 0, f"stdout={res_ok.stdout!r} stderr={res_ok.stderr!r}")
            data = json.loads(res_ok.stdout)
            self.assertEqual(data["target"], "127.0.0.1")
            self.assertEqual(data["port"], port)
            self.assertEqual(data["scheme"], "http")
            self.assertEqual(data["status"], "ok")
            self.assertIsNone(data["failed_layer"])
            self.assertTrue(data["summary"])
            steps = data["steps"]
            self.assertEqual(len(steps), 5)
            self.assertEqual(
                [s["name"] for s in steps],
                ["interface", "gateway", "dns", "tcp", "http"],
            )
            for idx, step in enumerate(steps, 1):
                self.assertEqual(step["layer"], idx)
                self.assertIsInstance(step["duration_ms"], int)
                self.assertGreaterEqual(step["duration_ms"], 0)
            self.assertEqual(steps[0]["status"], "ok")
            self.assertIn(steps[1]["status"], {"ok", "warn", "skip"})
            self.assertEqual(steps[2]["status"], "ok")
            self.assertEqual(steps[3]["status"], "ok")
            self.assertEqual(steps[4]["status"], "ok")
            self.assertIn("HTTP 200", steps[4]["detail"])

            res_text = self._run_sh(
                NET_DIAGNOSE_SH,
                "--host",
                "127.0.0.1",
                "--port",
                str(port),
                "--scheme",
                "http",
                "--timeout",
                "3",
            )
            self.assertEqual(res_text.returncode, 0, res_text.stderr)
            lines = [ln for ln in res_text.stdout.splitlines() if ln.strip()]
            self.assertEqual(len(lines), 6)
            self.assertTrue(lines[-1].startswith("Summary:"))
        finally:
            _stop_process(proc)

        unused_port = _find_unused_port()
        res_closed = self._run_sh(
            NET_DIAGNOSE_SH,
            "--host",
            "127.0.0.1",
            "--port",
            str(unused_port),
            "--scheme",
            "http",
            "--timeout",
            "2",
            "--json",
        )
        self.assertEqual(res_closed.returncode, 1, f"stdout={res_closed.stdout!r} stderr={res_closed.stderr!r}")
        closed = json.loads(res_closed.stdout)
        self.assertEqual(closed["status"], "fail")
        self.assertEqual(closed["failed_layer"], "tcp")
        self.assertEqual(closed["steps"][3]["status"], "fail")
        self.assertEqual(closed["steps"][4]["status"], "skip")

        res_dns = self._run_sh(
            NET_DIAGNOSE_SH,
            "--host",
            "yok.invalid",
            "--port",
            "443",
            "--scheme",
            "https",
            "--timeout",
            "2",
            "--json",
        )
        self.assertEqual(res_dns.returncode, 1, f"stdout={res_dns.stdout!r} stderr={res_dns.stderr!r}")
        dns_data = json.loads(res_dns.stdout)
        self.assertEqual(dns_data["status"], "fail")
        self.assertEqual(dns_data["failed_layer"], "dns")
        self.assertEqual(dns_data["steps"][2]["status"], "fail")
        self.assertEqual(dns_data["steps"][3]["status"], "skip")
        self.assertEqual(dns_data["steps"][4]["status"], "skip")

    @unittest.skipIf(hasattr(os, "geteuid") and os.geteuid() == 0, "root can read every file")
    def test_unreadable_input_is_never_reported_as_success(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp)
            hidden = base / "hidden.conf"
            hidden.write_text("PasswordAuthentication yes\n", encoding="utf-8")
            hidden.chmod(0)
            cfg = base / "sshd_config"
            cfg.write_text(f"Include {hidden}\nPasswordAuthentication no\n", encoding="utf-8")
            res = self._run_sh(SSH_AUDIT_SH, "--config", str(cfg), "--ssh-dir", str(base / "none"), "--json")
            by_check = {f["check"]: f["status"] for f in json.loads(res.stdout)["findings"]}
            self.assertEqual(by_check["PasswordAuthentication"], "unchecked", res.stdout)

            # A repeated directive on the last line used to stop the script silently.
            cfg.write_text("PasswordAuthentication no\nPasswordAuthentication yes\n", encoding="utf-8")
            res = self._run_sh(SSH_AUDIT_SH, "--config", str(cfg), "--ssh-dir", str(base / "none"))
            self.assertIn("PasswordAuthentication", res.stdout)

            tree = base / "tree"
            (tree / "secret").mkdir(parents=True)
            (tree / "secret" / "b").write_text("b", encoding="utf-8")
            (tree / "secret").chmod(0)
            manifest = base / "m.sha256"
            res = self._run_sh(FOLDER_INTEGRITY_SH, "--path", str(tree), "--manifest", str(manifest), "--create")
            (tree / "secret").chmod(0o755)
            self.assertEqual(res.returncode, 2, res.stdout)
            self.assertFalse(manifest.exists())

    def test_verified_backup_handles_readonly_folder_and_outside_symlink(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "src"
            (src / "ro").mkdir(parents=True)
            (src / "ro" / "f").write_text("x", encoding="utf-8")
            (src / "link").symlink_to("../outside/missing.txt")
            (src / "ro").chmod(0o555)
            work = Path(tmp) / "work"
            work.mkdir()
            dest = Path(tmp) / "dest"
            dest.mkdir()
            res = self._run_sh(
                VERIFIED_BACKUP_SH, "--source", str(src), "--dest", str(dest), "--json",
                env={**os.environ, "TMPDIR": str(work)},
            )
            (src / "ro").chmod(0o755)
            self.assertEqual(res.returncode, 0, res.stdout + res.stderr)
            self.assertTrue(json.loads(res.stdout)["verified"])
            self.assertEqual(list(work.iterdir()), [])

    def test_net_diagnose_falls_back_when_first_address_is_unreachable(self) -> None:
        proc, port = _start_ephemeral_server()
        try:
            with tempfile.TemporaryDirectory() as tmp:
                mock = Path(tmp) / "getent"
                # Nothing listens on ::1 or 127.0.0.2; only 127.0.0.1 answers.
                mock.write_text(
                    "#!/usr/bin/env bash\n"
                    'printf "::1 STREAM localhost\\n127.0.0.2 STREAM\\n127.0.0.1 STREAM\\n"\n',
                    encoding="utf-8",
                    newline="\n",
                )
                mock.chmod(0o755)
                env = dict(os.environ)
                env["PATH"] = f"{tmp}:{env.get('PATH', '')}"
                res = self._run_sh(
                    NET_DIAGNOSE_SH, "--host", "localhost", "--port", str(port),
                    "--scheme", "http", "--timeout", "3", "--json", env=env,
                )
                steps = json.loads(res.stdout)["steps"]
                self.assertEqual(steps[3]["status"], "ok", res.stdout)
                self.assertIn("127.0.0.1", steps[3]["detail"])
        finally:
            _stop_process(proc)

    def test_net_diagnose_mock_gateway_warn_and_no_interface(self) -> None:
        proc, port = _start_ephemeral_server()
        try:
            with tempfile.TemporaryDirectory() as tmp:
                mock_ip = Path(tmp) / "ip"
                mock_ip.write_text(
                    "#!/usr/bin/env bash\n"
                    'if [[ "$*" == *"route show default"* ]]; then\n'
                    '  printf "default via 192.0.2.1 dev eth0\\n"\n'
                    "else\n"
                    '  printf "2: eth0 inet 192.0.2.10/24 brd 192.0.2.255 scope global eth0\\n"\n'
                    "fi\n",
                    encoding="utf-8",
                    newline="\n",
                )
                mock_ip.chmod(mock_ip.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

                mock_ping = Path(tmp) / "ping"
                mock_ping.write_text(
                    "#!/usr/bin/env bash\nexit 1\n",
                    encoding="utf-8",
                    newline="\n",
                )
                mock_ping.chmod(mock_ping.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

                env = dict(os.environ)
                env["PATH"] = f"{tmp}:{env.get('PATH', '')}"

                res_warn = self._run_sh(
                    NET_DIAGNOSE_SH,
                    "--host",
                    "127.0.0.1",
                    "--port",
                    str(port),
                    "--scheme",
                    "http",
                    "--timeout",
                    "3",
                    "--json",
                    env=env,
                )
                self.assertEqual(res_warn.returncode, 0, res_warn.stderr)
                warn_data = json.loads(res_warn.stdout)
                self.assertEqual(warn_data["status"], "ok")
                self.assertIsNone(warn_data["failed_layer"])
                self.assertEqual(warn_data["steps"][0]["status"], "ok")
                self.assertEqual(warn_data["steps"][1]["status"], "warn")
                self.assertEqual(warn_data["steps"][4]["status"], "ok")

                # Now simulate Wi-Fi / interface down: ip outputs nothing.
                mock_ip.write_text("#!/usr/bin/env bash\nexit 0\n", encoding="utf-8", newline="\n")
                res_down = self._run_sh(
                    NET_DIAGNOSE_SH,
                    "--host",
                    "127.0.0.1",
                    "--port",
                    str(port),
                    "--scheme",
                    "http",
                    "--timeout",
                    "2",
                    "--json",
                    env=env,
                )
                self.assertEqual(res_down.returncode, 1, res_down.stderr)
                down_data = json.loads(res_down.stdout)
                self.assertEqual(down_data["status"], "fail")
                self.assertEqual(down_data["failed_layer"], "interface")
                self.assertEqual(down_data["steps"][0]["status"], "fail")
                self.assertEqual(down_data["steps"][1]["status"], "skip")
        finally:
            _stop_process(proc)

    def test_verified_backup_help_validation_and_safety(self) -> None:
        res_help = self._run_sh(VERIFIED_BACKUP_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "kaynak klasor"
            nested_dest = src / "alt"
            nested_dest.mkdir(parents=True)
            dest = Path(tmp) / "hedef klasor"
            dest.mkdir()
            fake_archive = Path(tmp) / "mevcut.tar.gz"
            fake_archive.write_bytes(b"not a tar")

            bad_cases = [
                (("--dest", str(dest)), "--source is required"),
                (("--source", str(src)), "--dest is required"),
                (
                    ("--source", str(Path(tmp) / "yok"), "--dest", str(dest)),
                    "source directory not found",
                ),
                (
                    ("--source", str(src), "--dest", str(Path(tmp) / "yok")),
                    "destination directory not found",
                ),
                (
                    ("--source", str(src), "--dest", str(src)),
                    "equal to or inside source directory",
                ),
                (
                    ("--source", str(src), "--dest", str(nested_dest)),
                    "equal to or inside source directory",
                ),
                (
                    ("--source", str(src), "--dest", str(dest), "--name", ""),
                    "invalid archive --name",
                ),
                (
                    ("--source", str(src), "--dest", str(dest), "--name", "../escape.tar.gz"),
                    "invalid archive --name",
                ),
                (
                    ("--source", str(src), "--dest", str(dest), "--name", "a/b.tar.gz"),
                    "invalid archive --name",
                ),
                (
                    ("--source", str(src), "--dest", str(dest), "--name", "a..b.tar.gz"),
                    "invalid archive --name",
                ),
                (
                    ("--source", str(src), "--dest", str(dest), "--json", "--dry-run"),
                    "use either --json or --dry-run",
                ),
                (
                    (
                        "--source",
                        str(src),
                        "--dest",
                        str(dest),
                        "--verify-only",
                        str(fake_archive),
                    ),
                    "--verify-only cannot be combined",
                ),
                (
                    (
                        "--source",
                        str(src),
                        "--name",
                        "x.tar.gz",
                        "--verify-only",
                        str(fake_archive),
                    ),
                    "--verify-only cannot be combined",
                ),
                (("--bogus",), "unknown argument"),
                (("--", "extra"), "unexpected positional argument"),
            ]
            for args, expected in bad_cases:
                with self.subTest(args=args):
                    res = self._run_sh(VERIFIED_BACKUP_SH, *args)
                    self.assertEqual(
                        res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                    )
                    self.assertIn(expected, res.stderr)
                    self.assertEqual(res.stdout.strip(), "")

    def test_verified_backup_lifecycle_turkish_overwrite_corruption_and_cleanup(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "proje kaynak"
            nested = src / "belgeler"
            nested.mkdir(parents=True)
            f_tr = nested / "rapor örneği.txt"
            f_note = src / "notlar.txt"
            f_tr.write_text("Türkçe içerik ve boşluklu yol\n", encoding="utf-8")
            f_note.write_text("kısa not\n", encoding="utf-8")

            dest = Path(tmp) / "yedekler"
            dest.mkdir()
            isolated_tmp = Path(tmp) / "iso_temp"
            isolated_tmp.mkdir()
            env = dict(os.environ)
            env["TMPDIR"] = str(isolated_tmp)

            res_dry = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--dest",
                str(dest),
                "--name",
                "yedek-test.tar.gz",
                "--dry-run",
                env=env,
            )
            self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
            self.assertIn("Dry-Run: would back up 2 file(s)", res_dry.stdout)
            self.assertEqual(list(dest.iterdir()), [])
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            res_ok = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--dest",
                str(dest),
                "--name",
                "yedek-test.tar.gz",
                "--json",
                env=env,
            )
            self.assertEqual(res_ok.returncode, 0, f"stdout={res_ok.stdout!r} stderr={res_ok.stderr!r}")
            data = json.loads(res_ok.stdout)
            self.assertEqual(data["file_count"], 2)
            self.assertGreater(data["size_bytes"], 0)
            self.assertTrue(data["verified"])
            self.assertEqual(data["status"], "verified")
            archive_path = Path(data["archive"])
            self.assertTrue(archive_path.is_file())
            self.assertEqual([p.name for p in dest.iterdir()], ["yedek-test.tar.gz"])
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # Re-running with same name refuses overwrite and preserves archive.
            orig_bytes = archive_path.read_bytes()
            res_dup = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--dest",
                str(dest),
                "--name",
                "yedek-test.tar.gz",
                env=env,
            )
            self.assertEqual(res_dup.returncode, 2, res_dup.stderr)
            self.assertIn("already exists", res_dup.stderr)
            self.assertEqual(archive_path.read_bytes(), orig_bytes)

            # Default dated archive in text mode preserves existing archive too.
            res_text = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--dest",
                str(dest),
                env=env,
            )
            self.assertEqual(res_text.returncode, 0, res_text.stderr)
            self.assertIn("Status    : verified", res_text.stdout)
            self.assertIn("Files     : 2", res_text.stdout)
            self.assertEqual(len(list(dest.glob("*.tar.gz"))), 2)
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # --verify-only on intact archive succeeds and leaks zero temp dirs.
            res_v_ok = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--verify-only",
                str(archive_path),
                "--json",
                env=env,
            )
            self.assertEqual(res_v_ok.returncode, 0, res_v_ok.stderr)
            self.assertTrue(json.loads(res_v_ok.stdout)["verified"])
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # Corrupted archive (truncated bytes) fails with exit 1 and leaks zero temp dirs.
            corrupt_path = Path(tmp) / "bozuk.tar.gz"
            corrupt_path.write_bytes(orig_bytes[: max(10, len(orig_bytes) // 2)])
            res_corrupt = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--verify-only",
                str(corrupt_path),
                env=env,
            )
            self.assertEqual(res_corrupt.returncode, 1, f"stdout={res_corrupt.stdout!r} stderr={res_corrupt.stderr!r}")
            self.assertTrue(res_corrupt.stderr.strip())
            self.assertEqual(list(isolated_tmp.iterdir()), [])

            # Valid archive vs modified source file fails with exit 1, reports failure JSON, leaks zero temp dirs.
            f_tr.write_text("değiştirilmiş içerik\n", encoding="utf-8")
            res_mismatch = self._run_sh(
                VERIFIED_BACKUP_SH,
                "--source",
                str(src),
                "--verify-only",
                str(archive_path),
                "--json",
                env=env,
            )
            self.assertEqual(res_mismatch.returncode, 1, f"stdout={res_mismatch.stdout!r} stderr={res_mismatch.stderr!r}")
            self.assertTrue(res_mismatch.stderr.strip())
            mismatch_json = json.loads(res_mismatch.stdout)
            self.assertFalse(mismatch_json["verified"])
            self.assertEqual(mismatch_json["status"], "failed")
            self.assertEqual(list(isolated_tmp.iterdir()), [])

    def test_ssh_audit_help_dry_run_and_validation(self) -> None:
        res_help = self._run_sh(SSH_AUDIT_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = self._run_sh(SSH_AUDIT_SH, "--dry-run")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        bad_cases = [
            (("--json", "--dry-run"), "use either --json or --dry-run"),
            (("--ssh-dir", ""), "--ssh-dir cannot be empty"),
            (("--config", ""), "--config cannot be empty"),
            (("--bogus",), "unknown argument"),
            (("--", "extra"), "unexpected positional argument"),
        ]
        for args, expected in bad_cases:
            with self.subTest(args=args):
                res = self._run_sh(SSH_AUDIT_SH, *args)
                self.assertEqual(
                    res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                )
                self.assertIn(expected, res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_ssh_audit_hardened_weak_include_missing_unchecked_and_no_secret_leak(self) -> None:
        secret_sentinel = "SECRET_SENTINEL_DO_NOT_PRINT"
        fake_key_body = (
            "-----BEGIN OPENSSH PRIVATE KEY-----\n"
            f"{secret_sentinel}\n"
            "-----END OPENSSH PRIVATE KEY-----\n"
        )

        with tempfile.TemporaryDirectory() as tmp:
            ssh_dir = Path(tmp) / "dot_ssh"
            ssh_dir.mkdir(mode=0o700)
            os.chmod(ssh_dir, 0o700)

            priv_key = ssh_dir / "id_ed25519"
            priv_key.write_text(fake_key_body, encoding="utf-8")
            os.chmod(priv_key, 0o600)

            custom_key = ssh_dir / "deploy_key"
            custom_key.write_text(fake_key_body, encoding="utf-8")
            os.chmod(custom_key, 0o600)

            (ssh_dir / "id_ed25519.pub").write_text("ssh-ed25519 AAAAC3Nza test\n", encoding="utf-8")
            (ssh_dir / "config").write_text("Host demo\n  HostName 127.0.0.1\n", encoding="utf-8")

            dropin_dir = Path(tmp) / "sshd_config.d"
            dropin_dir.mkdir()
            (dropin_dir / "00-parola-kapali.conf").write_text(
                "PasswordAuthentication no\n", encoding="utf-8"
            )

            hardened_cfg = Path(tmp) / "sshd_config_hardened"
            hardened_text = (
                "Include sshd_config.d/*.conf\n"
                "PasswordAuthentication yes\n"
                "PermitRootLogin no\n"
                "PubkeyAuthentication yes\n"
                "Match User fallback\n"
                "  PermitRootLogin yes\n"
            )
            hardened_cfg.write_text(hardened_text, encoding="utf-8")

            res_ok = self._run_sh(
                SSH_AUDIT_SH,
                "--ssh-dir",
                str(ssh_dir),
                "--config",
                str(hardened_cfg),
                "--json",
            )
            self.assertEqual(res_ok.returncode, 0, f"stdout={res_ok.stdout!r} stderr={res_ok.stderr!r}")
            self.assertNotIn(secret_sentinel, res_ok.stdout)
            self.assertNotIn(secret_sentinel, res_ok.stderr)
            ok_data = json.loads(res_ok.stdout)
            self.assertEqual(ok_data["status"], "ok")
            self.assertEqual(ok_data["warn_count"], 0)
            self.assertEqual(ok_data["unchecked_count"], 0)
            by_check = {f["check"]: f for f in ok_data["findings"]}
            self.assertEqual(by_check["PasswordAuthentication"]["status"], "ok")
            self.assertEqual(by_check["PermitRootLogin"]["status"], "ok")
            self.assertEqual(by_check["PubkeyAuthentication"]["status"], "ok")
            self.assertEqual(by_check["ssh_dir"]["status"], "ok")
            self.assertEqual(by_check["key:id_ed25519"]["status"], "ok")
            self.assertEqual(by_check["key:deploy_key"]["status"], "ok")

            res_text = self._run_sh(
                SSH_AUDIT_SH,
                "--ssh-dir",
                str(ssh_dir),
                "--config",
                str(hardened_cfg),
            )
            self.assertEqual(res_text.returncode, 0, res_text.stderr)
            self.assertIn("SCOPE", res_text.stdout)
            self.assertIn("PasswordAuthentication", res_text.stdout)
            self.assertNotIn(secret_sentinel, res_text.stdout)

            # Weak config + loose permissions (644 on key, 755 on .ssh).
            weak_cfg = Path(tmp) / "sshd_config_weak"
            weak_cfg.write_text(
                "PasswordAuthentication yes\n"
                "PermitRootLogin yes\n"
                "PubkeyAuthentication no\n",
                encoding="utf-8",
            )
            os.chmod(priv_key, 0o644)
            os.chmod(ssh_dir, 0o755)
            res_warn = self._run_sh(
                SSH_AUDIT_SH,
                "--ssh-dir",
                str(ssh_dir),
                "--config",
                str(weak_cfg),
                "--json",
            )
            self.assertEqual(res_warn.returncode, 1, f"stdout={res_warn.stdout!r} stderr={res_warn.stderr!r}")
            self.assertNotIn(secret_sentinel, res_warn.stdout)
            self.assertNotIn(secret_sentinel, res_warn.stderr)
            warn_data = json.loads(res_warn.stdout)
            self.assertEqual(warn_data["status"], "warn")
            self.assertGreaterEqual(warn_data["warn_count"], 5)
            warn_by_check = {f["check"]: f for f in warn_data["findings"]}
            self.assertEqual(warn_by_check["PasswordAuthentication"]["status"], "warn")
            self.assertEqual(warn_by_check["PermitRootLogin"]["status"], "warn")
            self.assertEqual(warn_by_check["PubkeyAuthentication"]["status"], "warn")
            self.assertEqual(warn_by_check["ssh_dir"]["status"], "warn")
            self.assertEqual(warn_by_check["key:id_ed25519"]["status"], "warn")

            # Read-only guarantee.
            self.assertEqual(hardened_cfg.read_text(encoding="utf-8"), hardened_text)
            self.assertEqual(priv_key.read_text(encoding="utf-8"), fake_key_body)

            # Missing server config + missing .ssh dir -> exit 0 (not an error).
            res_missing = self._run_sh(
                SSH_AUDIT_SH,
                "--ssh-dir",
                str(Path(tmp) / "missing_ssh"),
                "--config",
                str(Path(tmp) / "missing_sshd_config"),
                "--json",
            )
            self.assertEqual(res_missing.returncode, 0, res_missing.stderr)
            missing_data = json.loads(res_missing.stdout)
            self.assertEqual(missing_data["status"], "ok")
            self.assertEqual(missing_data["warn_count"], 0)
            self.assertTrue(all(f["status"] == "info" for f in missing_data["findings"]))

            # Unreadable config -> 'unchecked', never 'ok' (when non-root).
            if os.geteuid() != 0:
                unreadable_cfg = Path(tmp) / "sshd_config_denied"
                unreadable_cfg.write_text("PasswordAuthentication no\n", encoding="utf-8")
                os.chmod(unreadable_cfg, 0o000)
                try:
                    res_un = self._run_sh(
                        SSH_AUDIT_SH,
                        "--ssh-dir",
                        str(Path(tmp) / "missing_ssh"),
                        "--config",
                        str(unreadable_cfg),
                        "--json",
                    )
                    self.assertEqual(res_un.returncode, 0, res_un.stderr)
                    un_data = json.loads(res_un.stdout)
                    self.assertGreaterEqual(un_data["unchecked_count"], 3)
                    server_statuses = [
                        f["status"] for f in un_data["findings"] if f["scope"] == "server"
                    ]
                    self.assertTrue(all(s == "unchecked" for s in server_statuses))
                finally:
                    os.chmod(unreadable_cfg, 0o600)

    def test_hardware_report_help_dry_run_and_validation(self) -> None:
        res_help = self._run_sh(HARDWARE_REPORT_SH, "--help")
        self.assertEqual(res_help.returncode, 0, res_help.stderr)
        self.assertIn("Exit codes:", res_help.stdout)

        res_dry = self._run_sh(HARDWARE_REPORT_SH, "--dry-run")
        self.assertEqual(res_dry.returncode, 0, res_dry.stderr)
        self.assertIn("Dry-Run: No system changes performed.", res_dry.stdout)

        bad_cases = [
            (("--json", "--dry-run"), "use either --json or --dry-run"),
            (("--bogus",), "unknown argument"),
            (("--", "extra"), "unexpected positional argument"),
        ]
        for args, expected in bad_cases:
            with self.subTest(args=args):
                res = self._run_sh(HARDWARE_REPORT_SH, *args)
                self.assertEqual(
                    res.returncode, 2, f"stdout={res.stdout!r} stderr={res.stderr!r}"
                )
                self.assertIn(expected, res.stderr)
                self.assertEqual(res.stdout.strip(), "")

    def test_hardware_report_live_json_text_and_privacy(self) -> None:
        res_json = self._run_sh(HARDWARE_REPORT_SH, "--json")
        self.assertEqual(
            res_json.returncode,
            0,
            f"stdout={res_json.stdout!r} stderr={res_json.stderr!r}",
        )
        data = json.loads(res_json.stdout)
        expected_sections = {
            "virtualization",
            "cpu",
            "memory",
            "disks",
            "gpus",
            "motherboard",
            "uefi",
        }
        self.assertEqual(set(data.keys()), expected_sections)
        self.assertEqual(
            set(data["virtualization"].keys()), {"is_virtual", "environment"}
        )
        self.assertEqual(
            set(data["cpu"].keys()), {"name", "cores", "logical_processors"}
        )
        self.assertEqual(
            set(data["memory"].keys()),
            {"total_gb", "slots_used", "slots_total", "max_capacity_gb"},
        )
        if isinstance(data["disks"], list):
            for disk in data["disks"]:
                self.assertEqual(
                    set(disk.keys()),
                    {"model", "media_type", "size_gb", "transport"},
                )
        else:
            self.assertEqual(data["disks"], "unchecked")
        if isinstance(data["gpus"], list):
            for gpu in data["gpus"]:
                self.assertEqual(set(gpu.keys()), {"name", "vram_gb"})
        else:
            self.assertEqual(data["gpus"], "unchecked")
        self.assertEqual(
            set(data["motherboard"].keys()), {"manufacturer", "product"}
        )
        self.assertEqual(
            set(data["uefi"].keys()), {"vendor", "version", "release_date"}
        )

        res_text = self._run_sh(HARDWARE_REPORT_SH)
        self.assertEqual(res_text.returncode, 0, res_text.stderr)
        for header in (
            "[Virtualization]",
            "[CPU]",
            "[Memory]",
            "[Disks]",
            "[GPUs]",
            "[Motherboard]",
            "[UEFI]",
        ):
            self.assertIn(header, res_text.stdout)

        # Privacy assertion: zero hostname, username, or DMI serials in output.
        sensitive_tokens: list[str] = []
        for candidate in (socket.gethostname(), getpass.getuser()):
            tok = candidate.strip()
            if len(tok) >= 4:
                sensitive_tokens.append(tok)

        generic_placeholders = {
            "none",
            "default string",
            "to be filled by o.e.m.",
            "not specified",
            "system serial number",
        }
        for dmi_secret in (
            Path("/sys/class/dmi/id/board_serial"),
            Path("/sys/class/dmi/id/product_serial"),
            Path("/sys/class/dmi/id/product_uuid"),
        ):
            try:
                if dmi_secret.is_file():
                    val = dmi_secret.read_text(encoding="utf-8", errors="ignore").strip()
                    if len(val) >= 4 and val.lower() not in generic_placeholders:
                        sensitive_tokens.append(val)
            except OSError:
                pass

        combined_lower = (res_json.stdout + "\n" + res_text.stdout).lower()
        for secret in sensitive_tokens:
            self.assertNotIn(
                secret.lower(),
                combined_lower,
                f"Sensitive identifier leaked into hardware-report.sh output: {secret!r}",
            )


if __name__ == "__main__":
    unittest.main()
