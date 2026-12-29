"""Tests for the ready-to-use script pack (v1.1.0)."""

from __future__ import annotations

import http.server
import json
import os
import socket
import subprocess
import sys
import tempfile
import threading
import time
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = REPO_ROOT / "scripts"
WINDOWS = sys.platform == "win32"
OLD = time.time() - 40 * 86400


def _run(command: list[str], **kwargs: object) -> subprocess.CompletedProcess[str]:
    options: dict[str, object] = {
        "cwd": REPO_ROOT,
        "capture_output": True,
        # Windows PowerShell writes redirected output in the OEM code page.
        "encoding": "oem" if WINDOWS else "utf-8",
        "errors": "replace",
        "timeout": 120,
    }
    if "input" not in kwargs:
        options["stdin"] = subprocess.DEVNULL
    options.update(kwargs)
    return subprocess.run(command, **options)  # type: ignore[call-overload]


def _powershell(*args: str) -> list[str]:
    return ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", *args]


def _script(name: str, *args: str, **kwargs: object) -> subprocess.CompletedProcess[str]:
    """Runs the version of a script that belongs to this platform."""
    if WINDOWS:
        return _run(_powershell("-File", str(SCRIPTS / f"{name}.ps1"), *args), **kwargs)
    return _run([str(SCRIPTS / f"{name}.sh"), *args], **kwargs)


def _flag(posix: str) -> str:
    """Turns --dry-run into -DryRun on Windows."""
    if not WINDOWS:
        return posix
    special = {"--min-size-kb": "-MinSizeKB", "--timeout": "-TimeoutSec"}
    return special.get(posix, "-" + "".join(part.capitalize() for part in posix[2:].split("-")))


def _tree(root: Path) -> dict[str, bytes]:
    return {p.relative_to(root).as_posix(): p.read_bytes() for p in root.rglob("*") if p.is_file()}


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self) -> None:
        if self.path == "/slow":
            time.sleep(3)
        if self.path == "/moved":
            self.send_response(302)
            self.send_header("Location", "/ok")
            self.end_headers()
            return
        # The 404 page is large on purpose: .NET drops error pages over 64 KB by default.
        body = b"x" * 200_000 if self.path == "/missing" else b"ok"
        try:
            self.send_response(404 if self.path == "/missing" else 200)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        except OSError:
            pass

    def log_message(self, *args: object) -> None:
        pass


class TestFileScripts(unittest.TestCase):
    """The same behavior is expected from the .ps1 and .sh versions."""

    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        # A resolved path avoids 8.3 names such as RUNNER~1 on Windows.
        self.root = Path(os.path.realpath(temp.name)) / "Örnek klasör"
        self.root.mkdir()

    def write(self, name: str, data: str = "x", age: float | None = None) -> Path:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(data, encoding="utf-8")
        if age is not None:
            os.utime(path, (age, age))
        return path

    # bulk-rename

    def rename(self, find: str, replace: str, *args: str) -> subprocess.CompletedProcess[str]:
        return _script(
            "files/bulk-rename",
            _flag("--path"), str(self.root), _flag("--find"), find, _flag("--replace"), replace, *args,
        )

    def test_rename_preview_then_apply(self) -> None:
        self.write("IMG_1 yaz tatili.jpg", "bir")
        self.write("IMG_2 & $x.jpg", "iki")
        self.write("alt/IMG_3.jpg", "uc")
        before = _tree(self.root)

        preview = self.rename("IMG_", "tatil-")
        self.assertEqual(preview.returncode, 0, preview.stderr)
        self.assertIn("IMG_1 yaz tatili.jpg  ->  tatil-1 yaz tatili.jpg", preview.stdout)
        self.assertEqual(_tree(self.root), before)

        applied = self.rename("IMG_", "tatil-", _flag("--apply"), _flag("--yes"))
        self.assertEqual(applied.returncode, 0, applied.stderr)
        self.assertEqual(
            _tree(self.root),
            {"tatil-1 yaz tatili.jpg": b"bir", "tatil-2 & $x.jpg": b"iki", "alt/IMG_3.jpg": b"uc"},
        )

    def test_rename_treats_text_literally(self) -> None:
        self.write("a[1].txt")
        self.write("a1.txt")
        result = self.rename("[1]", "&", _flag("--apply"), _flag("--yes"))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(set(_tree(self.root)), {"a&.txt", "a1.txt"})

    def test_rename_conflicts_touch_nothing(self) -> None:
        self.write("a-1.txt", "bir")
        self.write("a1.txt", "iki")
        self.write("b-2.txt", "uc")
        before = _tree(self.root)
        exists = self.rename("-", "", _flag("--apply"), _flag("--yes")) if not WINDOWS else None
        if exists is None:
            # "powershell -File" cannot pass an empty string reliably, so use -Command.
            script = SCRIPTS / "files" / "bulk-rename.ps1"
            exists = _run(_powershell(
                "-Command", f"& '{script}' -Path '{self.root}' -Find '-' -Replace '' -Apply -Yes; exit $LASTEXITCODE"))
        self.assertEqual(exists.returncode, 1, exists.stdout)
        self.assertIn("already exists", exists.stderr)
        self.assertEqual(_tree(self.root), before)

        self.write("aaa.txt", "dort")
        self.write("aaaa.txt", "bes")
        before = _tree(self.root)
        same = self.rename("aa", "a", _flag("--apply"), _flag("--yes"))
        self.assertEqual(same.returncode, 1, same.stdout)
        self.assertIn("would both become aa.txt", same.stderr)
        self.assertEqual(_tree(self.root), before)

    def test_rename_no_match_and_usage(self) -> None:
        self.write("a.txt")
        self.assertEqual(self.rename("yok", "var").returncode, 0)
        self.assertEqual(self.rename("a", "b", _flag("--yes")).returncode, 2)
        self.assertEqual(self.rename("a", "b/c").returncode, 2)
        self.assertEqual(_script("files/bulk-rename", _flag("--find"), "a").returncode, 2)

    # organize-files

    def organize(self, *args: str, **kwargs: object) -> subprocess.CompletedProcess[str]:
        return _script("files/organize-files", _flag("--path"), str(self.root), *args, **kwargs)

    def test_organize_preview_apply_undo(self) -> None:
        for name in ("Güz fotoğrafı.JPG", "rapor.pdf", "film.mkv", "paket.tar.gz", "kur.exe", "ses.mp3"):
            self.write(name, name)
        self.write("yarim.crdownload")
        self.write("uzantisiz")
        self.write("alt/foto.png")
        before = _tree(self.root)

        preview = self.organize()
        self.assertEqual(preview.returncode, 0, preview.stderr)
        self.assertIn("6 files to move, 2 left in place", preview.stdout)
        self.assertEqual(_tree(self.root), before)

        applied = self.organize(_flag("--apply"), _flag("--yes"))
        self.assertEqual(applied.returncode, 0, applied.stderr)
        names = set(_tree(self.root)) - {".organize-files.log"}
        self.assertEqual(names, {
            "Images/Güz fotoğrafı.JPG", "Documents/rapor.pdf", "Videos/film.mkv", "Archives/paket.tar.gz",
            "Programs/kur.exe", "Audio/ses.mp3", "yarim.crdownload", "uzantisiz", "alt/foto.png",
        })

        undone = self.organize(_flag("--undo"), _flag("--yes"))
        self.assertEqual(undone.returncode, 0, undone.stderr)
        self.assertEqual(_tree(self.root), before)
        self.assertFalse((self.root / "Images").exists())
        self.assertIn("Nothing to undo", self.organize(_flag("--undo"), _flag("--yes")).stdout)

    def test_organize_never_overwrites(self) -> None:
        self.write("a.pdf", "yeni")
        self.write("Documents/a.pdf", "eski")
        self.write("b.pdf", "b")
        result = self.organize(_flag("--apply"), _flag("--yes"))
        self.assertEqual(result.returncode, 0, result.stderr)
        tree = _tree(self.root)
        self.assertEqual((tree["a.pdf"], tree["Documents/a.pdf"], tree["Documents/b.pdf"]), (b"yeni", b"eski", b"b"))

        self.write("b.pdf", "sonradan")
        undone = self.organize(_flag("--undo"), _flag("--yes"))
        self.assertEqual(undone.returncode, 1, undone.stdout)
        tree = _tree(self.root)
        self.assertEqual((tree["b.pdf"], tree["Documents/b.pdf"]), (b"sonradan", b"b"))

    def test_organize_undo_ignores_foreign_log_lines(self) -> None:
        self.write("alt/x.txt", "x")
        self.write("Images/a.png", "a")
        (self.root / ".organize-files.log").write_text(
            "alt/x.txt\n../disari.txt\nImages/../alt/x.txt\nImages/a.png\n", encoding="utf-8")
        result = self.organize(_flag("--undo"), _flag("--yes"))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(set(_tree(self.root)), {"alt/x.txt", "a.png"})

    def test_organize_refuses_dangerous_targets(self) -> None:
        for target in (str(Path.home()), Path.home().anchor):
            result = _script("files/organize-files", _flag("--path"), target)
            self.assertEqual(result.returncode, 2, f"{target}: {result.stdout}")
        (self.root / ".git").mkdir()
        self.assertEqual(self.organize().returncode, 2)

    def test_changes_need_confirmation(self) -> None:
        self.write("a.pdf")
        self.write("eski.txt", age=OLD)
        before = _tree(self.root)
        calls = [
            ("files/organize-files", (_flag("--apply"),)),
            ("files/bulk-rename", (_flag("--find"), "a", _flag("--replace"), "b", _flag("--apply"))),
        ]
        for name, args in calls:
            with self.subTest(name=name):
                result = _script(name, _flag("--path"), str(self.root), *args, input="n\n")
                # Bash reads the answer; PowerShell refuses redirected input.
                self.assertEqual(result.returncode, 2 if WINDOWS else 0, result.stderr)
                self.assertEqual(_tree(self.root), before)

    # duplicate-files

    def test_duplicates_groups_and_json(self) -> None:
        big = "a" * 5000
        self.write("bir.bin", big)
        self.write("alt/iki kopya ş.bin", big)
        self.write("uc.bin", big)
        self.write("ayni-boy.bin", "b" * 5000)
        self.write("kucuk1.txt", "k")
        self.write("kucuk2.txt", "k")
        self.write("bos1.txt", "")
        self.write("bos2.txt", "")
        before = _tree(self.root)
        result = _script("files/duplicate-files", _flag("--path"), str(self.root), _flag("--json"))
        self.assertEqual(result.returncode, 0, result.stderr)
        data = {k.lower().replace("_", ""): v for k, v in json.loads(result.stdout).items()}
        self.assertEqual((data["wastedbytes"], data["skipped"], len(data["groups"])), (10000, 0, 1))
        group = {k.lower().replace("_", ""): v for k, v in data["groups"][0].items()}
        self.assertEqual(sorted(group["files"]), sorted(["alt/iki kopya ş.bin", "bir.bin", "uc.bin"]))
        self.assertEqual((group["count"], group["sizebytes"]), (3, 5000))

        small = _script("files/duplicate-files", _flag("--path"), str(self.root), _flag("--min-size-kb"), "0")
        self.assertIn("2 duplicate groups", small.stdout)
        self.assertEqual(_tree(self.root), before)

    def test_duplicates_none_and_usage(self) -> None:
        self.write("tek.bin", "a" * 5000)
        empty = _script("files/duplicate-files", _flag("--path"), str(self.root), _flag("--json"))
        data = {k.lower().replace("_", ""): v for k, v in json.loads(empty.stdout).items()}
        self.assertEqual(data["groups"], [])
        self.assertEqual(_script("files/duplicate-files", _flag("--path"), str(self.root / "yok")).returncode, 2)
        self.assertEqual(_script("files/duplicate-files", _flag("--min-size-kb"), "-1").returncode, 2)

    # temp-cleanup

    def cleanup(self, *args: str, **kwargs: object) -> subprocess.CompletedProcess[str]:
        return _script("system/temp-cleanup", _flag("--path"), str(self.root), *args, **kwargs)

    def make_old(self, name: str) -> Path:
        path = self.write(name, "eski", age=OLD)
        if WINDOWS:
            quoted = str(path).replace("'", "''")
            _run(_powershell("-Command", f"[IO.File]::SetCreationTime('{quoted}', (Get-Date).AddDays(-40))"))
        return path

    def test_cleanup_deletes_only_old_files(self) -> None:
        old = self.make_old("alt/eski dosya ş.tmp")
        fresh = self.write("yeni.tmp")
        # Extracted archives keep an old write time but were created just now.
        extracted = self.write("acilan.tmp")
        os.utime(extracted, (time.time(), OLD))

        dry = self.cleanup(_flag("--dry-run"))
        self.assertEqual(dry.returncode, 0, dry.stderr)
        self.assertIn("1 files older than 7 days", dry.stdout)
        self.assertTrue(old.exists())

        refused = self.cleanup(input="n\n")
        self.assertEqual(refused.returncode, 2 if WINDOWS else 0, refused.stderr)
        self.assertTrue(old.exists())

        done = self.cleanup(_flag("--yes"))
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertIn("Deleted 1 files", done.stdout)
        self.assertFalse(old.exists())
        self.assertTrue(fresh.exists() and extracted.exists() and old.parent.is_dir())

    def test_cleanup_skips_open_files(self) -> None:
        old = self.make_old("acik.tmp")
        with old.open("rb"):
            result = self.cleanup(_flag("--yes"))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Skipped 1 files in use", result.stdout)
        self.assertTrue(old.exists())

    def test_cleanup_does_not_follow_links(self) -> None:
        outside = self.root.parent / "disari"
        outside.mkdir()
        victim = outside / "onemli.txt"
        victim.write_text("kalsin", encoding="utf-8")
        os.utime(victim, (OLD, OLD))
        link = self.root / "bag"
        if WINDOWS:
            _run(["cmd", "/c", "mklink", "/J", str(link), str(outside)])
            _run(_powershell("-Command", f"[IO.File]::SetCreationTime('{victim}', (Get-Date).AddDays(-40))"))
        else:
            link.symlink_to(outside, target_is_directory=True)
        self.assertTrue(link.exists())
        self.assertEqual(self.cleanup(_flag("--yes")).returncode, 0)
        self.assertTrue(victim.exists())

    def test_cleanup_refuses_dangerous_targets(self) -> None:
        targets = [str(Path.home()), Path.home().anchor]
        targets += [os.environ["SystemRoot"], os.environ["ProgramFiles"]] if WINDOWS else ["/etc", "/usr/share", "/var"]
        for target in targets:
            result = _script("system/temp-cleanup", _flag("--path"), target, _flag("--dry-run"))
            self.assertEqual(result.returncode, 2, f"{target}: {result.stdout}")
        # --yes is not accepted outside the temp folder.
        outside = _script("system/temp-cleanup", _flag("--path"), str(REPO_ROOT / "docs"), _flag("--yes"))
        self.assertEqual(outside.returncode, 2, outside.stdout)
        self.assertEqual(self.cleanup(_flag("--days"), "0").returncode, 2)
        self.assertEqual(self.cleanup(_flag("--dry-run"), _flag("--yes")).returncode, 2)


class TestServiceStatus(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        cls.server.daemon_threads = True
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()
        cls.base = f"http://127.0.0.1:{cls.server.server_address[1]}"

    @classmethod
    def tearDownClass(cls) -> None:
        cls.server.shutdown()
        cls.server.server_close()

    def check(self, *args: str) -> tuple[int, list[dict[str, object]]]:
        result = _script("network/service-status", *args, _flag("--json"))
        rows = json.loads(result.stdout)
        return result.returncode, [{k.lower().replace("_", ""): v for k, v in row.items()} for row in rows]

    def test_all_up(self) -> None:
        code, rows = self.check(f"{self.base}/ok", f"{self.base}/moved")
        self.assertEqual(code, 0)
        self.assertEqual([row["status"] for row in rows], [200, 200])

    def test_failures_are_reported_and_do_not_stop(self) -> None:
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", 0))
            closed = sock.getsockname()[1]
        code, rows = self.check(f"{self.base}/missing", f"http://127.0.0.1:{closed}", "http://yok.invalid", f"{self.base}/ok")
        self.assertEqual(code, 1)
        self.assertEqual([row["status"] for row in rows], [404, None, None, 200])
        self.assertEqual([row["error"] for row in rows], [None, "connect", "dns", None])
        self.assertEqual([row["ok"] for row in rows], [False, False, False, True])

    def test_timeout_and_table(self) -> None:
        code, rows = self.check(f"{self.base}/slow", _flag("--timeout"), "1")
        self.assertEqual((code, rows[0]["error"]), (1, "timeout"))
        table = _script("network/service-status", f"{self.base}/ok")
        self.assertIn("1 of 1 addresses are up.", table.stdout)

    def test_usage(self) -> None:
        for args in ([], ["ftp://example.com"], [self.base, _flag("--timeout"), "0"]):
            with self.subTest(args=args):
                self.assertEqual(_script("network/service-status", *args).returncode, 2)


@unittest.skipUnless(WINDOWS, "Windows PowerShell 5.1 tests")
class TestWindowsReports(unittest.TestCase):
    """Functions defined in the session replace the cmdlets inside the script."""

    def mocked(self, name: str, mocks: str, *args: str) -> tuple[int, str, str]:
        command = f"{mocks}; & '{SCRIPTS / (name + '.ps1')}' {' '.join(args)}; exit $LASTEXITCODE"
        result = _run(_powershell("-Command", command))
        return result.returncode, result.stdout, result.stderr

    def test_startup_report_live(self) -> None:
        result = _script("security/startup-report", "-Json")
        self.assertEqual(result.returncode, 0, result.stderr)
        data = json.loads(result.stdout)
        self.assertIn("service", {entry["Source"] for entry in data["Entries"]})
        self.assertEqual(_script("security/startup-report", "-Source", "x").returncode, 2)

    def test_startup_report_survives_an_unreadable_source(self) -> None:
        code, out, err = self.mocked("security/startup-report", "function Get-ScheduledTask { throw 'denied' }", "-Json")
        self.assertEqual(code, 0, err)
        data = json.loads(out)
        self.assertEqual(data["Skipped"], ["task"])
        self.assertTrue(data["Entries"])
        self.assertIn("Skipped: task", err)
        code, _, _ = self.mocked("security/startup-report", "function Get-ScheduledTask { throw 'denied' }", "-Source task")
        self.assertEqual(code, 1)

    FIREWALL = (
        "function Get-NetFirewallProfile { param($PolicyStore) "
        "  [pscustomobject]@{Name='Domain';Enabled='True'}; [pscustomobject]@{Name='Public';Enabled='False'} };"
        "function Get-NetFirewallPortFilter { param($PolicyStore) "
        "  [pscustomobject]@{InstanceID='a';Protocol='TCP';LocalPort=@('80','443')};"
        "  [pscustomobject]@{InstanceID='b';Protocol='UDP';LocalPort='53'} };"
        "function Get-NetFirewallAddressFilter { param($PolicyStore) "
        "  [pscustomobject]@{InstanceID='a';RemoteAddress='Any'};"
        "  [pscustomobject]@{InstanceID='b';RemoteAddress=@('10.0.0.0/8','LocalSubnet')} };"
        "function Get-NetFirewallRule { param($PolicyStore,$Direction,$Action,$Enabled) "
        "  if (\"$Direction $Action $Enabled\" -ne 'Inbound Allow True') { throw 'wrong query' }; "
        "  [pscustomobject]@{InstanceID='b';DisplayName='Dns';Profile='Private'};"
        "  [pscustomobject]@{InstanceID='a';DisplayName='Web';Profile='Any'} }"
    )

    def test_firewall_report(self) -> None:
        code, out, err = self.mocked("security/firewall-report", self.FIREWALL, "-Json")
        self.assertEqual(code, 0, err)
        data = json.loads(out)
        self.assertEqual(data["DisabledProfiles"], ["Public"])
        self.assertEqual(
            [(r["Name"], r["Port"], r["Source"], r["Open"]) for r in data["Rules"]],
            [("Web", "80,443", "Any", True), ("Dns", "53", "10.0.0.0/8,LocalSubnet", False)],
        )
        code, out, _ = self.mocked("security/firewall-report", self.FIREWALL, "-OpenOnly")
        self.assertEqual(code, 0)
        self.assertTrue(out.startswith("WARNING: the firewall is OFF for: Public"), out)
        self.assertNotIn("Dns", out)

    def test_firewall_report_live(self) -> None:
        result = _script("security/firewall-report", "-Json")
        self.assertIn(result.returncode, (0, 1))
        if result.returncode == 0:
            self.assertIn("Rules", json.loads(result.stdout))
        else:
            self.assertIn("elevated", result.stderr)

    def test_failed_logons(self) -> None:
        mocks = (
            "function New-Rec($u,$ip,$h) { $r = [pscustomobject]@{TimeCreated=(Get-Date '2026-01-02').AddHours($h);U=$u;I=$ip};"
            "  $r | Add-Member ScriptMethod ToXml { '<Event><EventData><Data Name=\"TargetUserName\">' + $this.U + "
            "    '</Data><Data Name=\"IpAddress\">' + $this.I + '</Data><Data Name=\"LogonType\">3</Data><Data Name=\"ProcessName\">C:\\x\\chrome.exe</Data></EventData></Event>' };"
            "  $r };"
            "function Get-WinEvent { param($ListLog,$FilterHashtable) if ($ListLog) { return 1 };"
            "  New-Rec 'ali' '10.0.0.5' 1; New-Rec 'root' '-' 2; New-Rec 'ali' '10.0.0.6' 3 }"
        )
        code, out, err = self.mocked("security/failed-logons", mocks, "-Json")
        self.assertEqual(code, 0, err)
        data = json.loads(out)
        self.assertEqual(data["Total"], 3)
        self.assertEqual(data["Accounts"], [{"Count": 2, "Account": "ali"}, {"Count": 1, "Account": "root"}])
        self.assertEqual([a["Source"] for a in data["Attempts"]], ["10.0.0.6", "local", "10.0.0.5"])
        self.assertEqual({a["Program"] for a in data["Attempts"]}, {"chrome.exe"})

    def test_failed_logons_separates_empty_from_denied(self) -> None:
        empty = (
            "function Get-WinEvent { [CmdletBinding()] param($ListLog,$FilterHashtable) if ($ListLog) { return 1 };"
            "  $PSCmdlet.ThrowTerminatingError((New-Object Management.Automation.ErrorRecord "
            "    (New-Object Exception 'none'), 'NoMatchingEventsFound', 'ObjectNotFound', $null)) }"
        )
        code, out, _ = self.mocked("security/failed-logons", empty)
        self.assertEqual(code, 0)
        self.assertIn("No failed logon recorded", out)
        denied = "function Get-WinEvent { param($ListLog,$FilterHashtable) throw 'denied' }"
        code, out, err = self.mocked("security/failed-logons", denied)
        self.assertEqual(code, 1)
        self.assertNotIn("No failed logon", out)
        self.assertIn("elevated", err)
        self.assertEqual(_script("security/failed-logons", "-Hours", "0").returncode, 2)

    @staticmethod
    def disk(health: str = "Healthy", bus: str = "NVMe", wear: str = "2", free: int = 50) -> str:
        return (
            "function Get-PhysicalDisk { [pscustomobject]@{DeviceId='0';FriendlyName='Disk X';MediaType='SSD';"
            f"  BusType='{bus}';HealthStatus='{health}';Size=100GB;SerialNumber='SECRET1'}} }};"
            f"function Get-StorageReliabilityCounter {{ [pscustomobject]@{{Wear={wear};Temperature=40}} }};"
            "function Get-Partition { param($DiskNumber) [pscustomobject]@{DriveLetter='C'} };"
            f"function Get-Volume {{ param($DriveLetter) [pscustomobject]@{{Size=100GB;SizeRemaining={free}GB}} }}"
        )

    def test_disk_health_states(self) -> None:
        cases = [
            (self.disk(), 0, "ok"),
            (self.disk(health="Warning"), 3, "warning"),
            (self.disk(wear="95"), 3, "warning"),
            (self.disk(free=5), 3, "warning"),
            (self.disk(wear="$null"), 4, "unchecked"),
            (self.disk(bus="File Backed Virtual"), 4, "unchecked"),
            ("function Get-PhysicalDisk { }", 4, "unchecked"),
        ]
        for mocks, expected, status in cases:
            with self.subTest(status=status, mocks=mocks[-60:]):
                code, out, err = self.mocked("hardware/disk-health", mocks, "-Json")
                self.assertEqual(code, expected, err)
                self.assertEqual(json.loads(out)["Status"], status)
                self.assertNotIn("SECRET1", out)
        code, out, _ = self.mocked("hardware/disk-health", self.disk())
        self.assertIn("C: 50% used, 50 GB free", out)

    @staticmethod
    def battery(design: str, full: str, cycles: str = "141") -> str:
        xml = (
            '<BatteryReport xmlns="http://schemas.microsoft.com/battery/2012"><Batteries><Battery>'
            f"<SerialNumber>SECRET1</SerialNumber><DesignCapacity>{design}</DesignCapacity>"
            f"<FullChargeCapacity>{full}</FullChargeCapacity><CycleCount>{cycles}</CycleCount>"
            "</Battery></Batteries></BatteryReport>"
        )
        return (
            "function Get-CimInstance { 1 };"
            f"function powercfg {{ $global:BatteryFile = $args[-1]; [IO.File]::WriteAllText($args[-1], '{xml}') }}"
        )

    def test_battery_report(self) -> None:
        code, out, err = self.mocked("hardware/battery-report", self.battery("50000", "40000"), "-Json")
        self.assertEqual(code, 0, err)
        self.assertEqual(json.loads(out)["Batteries"][0]["WearPercent"], 20)
        self.assertNotIn("SECRET1", out)
        code, out, _ = self.mocked("hardware/battery-report", self.battery("50000", "40000"), "-WarnPercent 20")
        self.assertEqual(code, 3)
        code, out, _ = self.mocked("hardware/battery-report", self.battery("0", "40000", "0"))
        self.assertEqual(code, 4)
        self.assertIn("wear unchecked", out)
        self.assertIn("cycles unchecked", out)
        code, out, _ = self.mocked("hardware/battery-report", "function Get-CimInstance { }")
        self.assertEqual((code, out.strip()), (5, "No battery found."))

    def test_battery_report_leaves_no_file(self) -> None:
        command = (
            f"{self.battery('50000', 'bozuk')}; $null = & '{SCRIPTS / 'hardware' / 'battery-report.ps1'}'; "
            "\"$($BatteryFile.Length -gt 0) $(Test-Path $BatteryFile)\""
        )
        self.assertEqual(_run(_powershell("-Command", command)).stdout.strip(), "True False")

    def test_device_problems(self) -> None:
        mocks = (
            "function Get-CimInstance { "
            "  [pscustomobject]@{Name='Kart';PNPClass='Net';ConfigManagerErrorCode=28;Present=$true;"
            "    PNPDeviceID='PCI\\VEN_8086&DEV_1234&SUBSYS_1\\SECRET1'};"
            "  [pscustomobject]@{Name='Eski';PNPClass='USB';ConfigManagerErrorCode=45;Present=$false;PNPDeviceID='USB\\VID_1&PID_2\\S'};"
            "  [pscustomobject]@{Name=$null;PNPClass=$null;ConfigManagerErrorCode=99;Present=$true;PNPDeviceID='ACPI\\X'} };"
            "function Get-PnpDeviceProperty { param($InstanceId,$KeyName) throw 'none' }"
        )
        code, out, err = self.mocked("hardware/device-problems", mocks, "-Json")
        self.assertEqual(code, 3, err)
        devices = json.loads(out)["Devices"]
        self.assertEqual([d["Id"] for d in devices], ["VEN_8086&DEV_1234", "unknown"])
        self.assertEqual([d["Meaning"] for d in devices], ["Driver is not installed", "not in table"])
        self.assertNotIn("SECRET1", out)
        code, out, _ = self.mocked("hardware/device-problems", "function Get-CimInstance { }")
        self.assertEqual((code, out.strip()), (0, "No device problem found."))


@unittest.skipIf(WINDOWS, "POSIX/Linux Bash tests")
class TestLinuxReports(unittest.TestCase):
    """Fake tools at the front of PATH replace the real ones."""

    def setUp(self) -> None:
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.env = {**os.environ, "PATH": f"{self.bin}:{os.environ['PATH']}"}

    def tool(self, name: str, body: str) -> None:
        path = self.bin / name
        path.write_text(f"#!/usr/bin/env bash\n{body}\n", encoding="utf-8")
        path.chmod(0o755)

    def report(self, name: str, *args: str, **env: str) -> tuple[int, str, str]:
        result = _script(name, *args, env={**self.env, **env})
        return result.returncode, result.stdout, result.stderr

    def test_help(self) -> None:
        for path in sorted(SCRIPTS.rglob("*.sh")):
            with self.subTest(path=path.name):
                result = _run([str(path), "--help"])
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(_run([str(path), "--yanlis"]).returncode, 2)

    def test_template(self) -> None:
        template = str(REPO_ROOT / "templates" / "script.sh")
        self.assertEqual(_run([template]).stdout, "Template OK.\n")
        self.assertIn("No system changes", _run([template, "--dry-run"]).stdout)
        wrong = _run([template, "--yanlis"])
        self.assertEqual(wrong.returncode, 2)
        self.assertIn("Usage:", wrong.stderr)

    def test_startup_report(self) -> None:
        self.tool("systemctl", (
            'case "$*" in\n'
            '  *--type=service*) echo "b.service enabled enabled"; echo "a.service enabled enabled"; echo "t@.service enabled" ;;\n'
            '  *--type=timer*) echo "yedek.timer enabled enabled" ;;\n'
            '  show*) echo "{ path=/bin/x ; argv[]=/bin/x --run \\"y\\" ; ignore_errors=no ; start_time=[n/a] }" ;;\n'
            'esac'
        ))
        self.tool("crontab", 'echo "@reboot /home/ali/basla.sh"; echo "0 5 * * * /bin/true"')
        autostart = self.root / "config" / "autostart"
        autostart.mkdir(parents=True)
        (autostart / "uygulama.desktop").write_text("[Desktop Entry]\nExec=/opt/uygulama --sessiz\n", encoding="utf-8")
        (autostart / "gizli.desktop").write_text("Exec=/opt/gizli\nHidden=true\n", encoding="utf-8")
        code, out, err = self.report("security/startup-report", "--json", XDG_CONFIG_HOME=str(self.root / "config"))
        self.assertEqual(code, 0, err)
        entries = [(e["source"], e["name"], e["command"]) for e in json.loads(out)["entries"]]
        self.assertIn(("service", "a.service", '/bin/x --run "y"'), entries)
        self.assertIn(("service", "t@.service", "unknown"), entries)
        self.assertIn(("session", "uygulama", "/opt/uygulama --sessiz"), entries)
        self.assertIn(("task", "crontab (user)", "/home/ali/basla.sh"), entries)
        self.assertIn(("task", "yedek.timer", "starts yedek.service"), entries)
        self.assertNotIn("gizli", {name for _, name, _ in entries})
        self.assertEqual(entries, sorted(entries))

        self.tool("systemctl", "exit 1")
        code, out, err = self.report("security/startup-report", "--json")
        self.assertEqual((code, json.loads(out)["skipped"]), (0, ["service"]))
        self.assertIn("Skipped: service", err)
        self.assertEqual(self.report("security/startup-report", "--source", "service")[0], 1)

    def test_firewall_report_needs_root(self) -> None:
        self.tool("id", "echo 1000")
        code, _, err = self.report("security/firewall-report")
        self.assertEqual(code, 1)
        self.assertIn("root", err)

    def firewall(self, *args: str) -> dict[str, object]:
        code, out, err = self.report("security/firewall-report", "--json", *args)
        self.assertEqual(code, 0, err)
        return json.loads(out)

    def test_firewall_report_ufw(self) -> None:
        self.tool("id", "echo 0")
        self.tool("ufw", (
            "cat <<'E'\nStatus: active\n\nTo                         Action      From\n"
            "--                         ------      ----\n"
            "22/tcp                     ALLOW       Anywhere\n"
            "80,443/tcp                 ALLOW       10.0.0.0/8                 # web\n"
            "25                         DENY        Anywhere\n"
            "22/tcp (v6)                LIMIT       Anywhere (v6)\nE"
        ))
        data = self.firewall()
        self.assertEqual((data["tool"], data["active"]), ("ufw", True))
        rows = [(r["open"], r["protocol"], r["port"], r["source"]) for r in data["rules"]]
        self.assertEqual(rows, [(True, "tcp", "22", "any"), (True, "tcp", "22", "any"), (False, "tcp", "80,443", "10.0.0.0/8")])
        self.assertEqual(len(self.firewall("--open-only")["rules"]), 2)

    def test_firewall_report_nft_and_iptables(self) -> None:
        self.tool("id", "echo 0")
        self.tool("ufw", 'echo "Status: inactive"')
        self.tool("nft", (
            "cat <<'E'\ntable inet filter {\n\tchain input {\n"
            "\t\ttype filter hook input priority filter; policy drop;\n"
            "\t\tct state established,related accept\n\t\tiif \"lo\" accept\n\t\ttcp dport 22 accept\n"
            "\t\tip saddr 10.0.0.0/8 tcp dport { 80, 443 } accept\n\t\ttcp dport 25 drop\n\t\tjump ozel\n\t}\n"
            "\tchain output {\n\t\ttype filter hook output priority filter; policy accept;\n\t\ttcp dport 99 accept\n\t}\n}\nE"
        ))
        data = self.firewall()
        rows = {(r["open"], r["port"], r["source"]) for r in data["rules"]}
        self.assertEqual(rows, {
            (True, "22", "any"), (False, "{ 80, 443 }", "10.0.0.0/8"), (False, "any", "loopback"), (False, "any", "replies"),
        })
        self.assertEqual(len(data["notes"]), 1)

        self.tool("nft", "exit 1")
        self.tool("iptables", (
            "cat <<'E'\n-P INPUT ACCEPT\n-A INPUT -s 10.0.0.0/8 -p tcp -m tcp --dport 80 -j ACCEPT\n"
            "-A INPUT -p tcp -m tcp --dport 22 -j ACCEPT\n-A INPUT -p tcp --dport 25 -j DROP\nE"
        ))
        data = self.firewall()
        self.assertEqual((data["tool"], data["active"]), ("iptables", True))
        self.assertEqual([(r["open"], r["port"]) for r in data["rules"]], [(True, "22"), (False, "80")])
        self.assertIn("WARNING", data["notes"][0])

        self.tool("iptables", 'echo "-P INPUT ACCEPT"')
        self.assertFalse(self.firewall()["active"])

    def test_failed_logons(self) -> None:
        self.tool("id", "echo 0")
        self.tool("journalctl", (
            "cat <<'E'\n"
            "2026-01-02T10:00:00+0300 host sshd[1]: Failed password for ali from 10.0.0.5 port 1 ssh2\n"
            "2026-01-02T11:00:00+0300 host sshd-session[2]: Failed password for invalid user x from 1.1.1.1 port 9 from 9.9.9.9 port 2 ssh2\n"
            "2026-01-02T12:00:00+0300 host sudo[3]: pam_unix(sudo:auth): authentication failure; logname= uid=1000 euid=0 tty=/dev/pts/0 ruser=ali rhost=  user=ali\n"
            "2026-01-02T12:30:00+0300 host sshd[4]: Accepted password for ali from 10.0.0.5 port 1 ssh2\nE"
        ))
        code, out, err = self.report("security/failed-logons", "--json")
        self.assertEqual(code, 0, err)
        data = json.loads(out)
        self.assertEqual(data["total"], 3)
        self.assertEqual(data["accounts"][0], {"count": 2, "account": "ali"})
        self.assertEqual([a["source"] for a in data["attempts"]], ["local (sudo)", "9.9.9.9", "10.0.0.5"])
        self.assertIn("3 failed logons", self.report("security/failed-logons")[1])

    def test_failed_logons_separates_empty_from_denied(self) -> None:
        self.tool("journalctl", "true")
        self.tool("id", 'if [ "$1" = -u ]; then echo 0; else echo root; fi')
        code, out, _ = self.report("security/failed-logons")
        self.assertEqual(code, 0)
        self.assertIn("No failed logon recorded", out)
        self.tool("id", 'if [ "$1" = -u ]; then echo 1000; else echo ali users; fi')
        code, out, err = self.report("security/failed-logons")
        self.assertEqual((code, out), (1, ""))
        self.assertIn("sudo", err)
        for bad in ("0", "8761", "x"):
            self.assertEqual(self.report("security/failed-logons", "--hours", bad)[0], 2)

    def disk(self, model: str = "Disk X", smart: str = "echo PASSED", used: int = 50) -> tuple[int, dict[str, object]]:
        self.tool("lsblk", (
            'case "$*" in\n'
            f'  *-P*) echo \'TYPE="disk" NAME="sda" ROTA="0" TRAN="sata" SIZE="107374182400" VENDOR="ATA     " MODEL="{model}"\'\n'
            '        echo \'TYPE="disk" NAME="zram0" ROTA="0" TRAN="" SIZE="1000" VENDOR="" MODEL=""\' ;;\n'
            '  *) echo; echo "/veri\\x20alani"; echo "[SWAP]" ;;\nesac'
        ))
        self.tool("smartctl", smart)
        self.tool("df", f'echo "Filesystem 1-blocks Used Available Capacity Mounted"; echo "/dev/sda1 100 50 53687091200 {used}% ${{@: -1}}"')
        code, out, err = self.report("hardware/disk-health", "--json")
        self.assertIn(code, (0, 3, 4), err)
        return code, json.loads(out)

    def test_disk_health_states(self) -> None:
        code, data = self.disk()
        self.assertEqual((code, data["status"]), (0, "ok"))
        self.assertEqual(len(data["disks"]), 1)
        self.assertEqual(data["disks"][0]["partitions"], [{"mount": "/veri alani", "used_percent": 50, "free_gb": 50.0}])
        self.assertEqual(self.disk(used=95)[0], 3)
        self.assertEqual(self.disk(smart="echo FAILED; exit 8")[0], 3)
        self.assertEqual(self.disk(smart="exit 2")[0], 4)
        # A virtual disk is never reported as healthy.
        code, data = self.disk(model="Virtual Disk")
        self.assertEqual((code, data["disks"][0]["health"]), (4, "unchecked"))

    def test_battery_report(self) -> None:
        def battery(name: str, **values: str) -> None:
            folder = self.root / "power" / name
            folder.mkdir(parents=True, exist_ok=True)
            for key, value in values.items():
                (folder / key).write_text(value + "\n", encoding="utf-8")

        env = {"POWER_SUPPLY_DIR": str(self.root / "power")}
        battery("AC", type="Mains")
        battery("fare", type="Battery", scope="Device")
        code, out, _ = self.report("hardware/battery-report", **env)
        self.assertEqual((code, out), (5, "No battery found.\n"))

        battery("BAT0", type="Battery", energy_full_design="50000000", energy_full="40000000", cycle_count="0")
        code, out, err = self.report("hardware/battery-report", "--json", **env)
        self.assertEqual(code, 0, err)
        row = json.loads(out)["batteries"][0]
        self.assertEqual((row["wear_percent"], row["design"], row["cycles"]), (20, 50000, "unchecked"))
        self.assertEqual(self.report("hardware/battery-report", "--warn-percent", "20", **env)[0], 3)

        battery("BAT0", energy_full="0")
        code, out, _ = self.report("hardware/battery-report", **env)
        self.assertEqual(code, 4)
        self.assertIn("wear unchecked,", out)

    def test_device_problems(self) -> None:
        bus = self.root / "bus"
        env = {"SYSFS_BUS_DIR": str(bus)}
        self.assertEqual(self.report("hardware/device-problems", **env)[0], 4)

        def device(path: str, driver: bool = False, **values: str) -> None:
            folder = bus / path
            folder.mkdir(parents=True)
            for key, value in values.items():
                (folder / key).write_text(value + "\n", encoding="utf-8")
            if driver:
                (folder / "driver").mkdir()

        device("pci/devices/0000:00:01.0", vendor="0x8086", device="0x1111", **{"class": "0x060400"})
        device("pci/devices/0000:00:02.0", driver=True, vendor="0x8086", device="0x2222", **{"class": "0x020000"})
        device("usb/devices/1-1", idVendor="046d", idProduct="c31c", product="Klavye")
        device("usb/devices/1-1:1.0", driver=True, bInterfaceClass="03")
        self.tool("lspci", "true")
        code, out, _ = self.report("hardware/device-problems", **env)
        self.assertEqual((code, out), (0, "No device problem found.\n"))

        device("pci/devices/0000:00:03.0", vendor="0x10ec", device="0x3333", **{"class": "0x028000"})
        device("usb/devices/1-1:1.1", bInterfaceClass="ff")
        code, out, _ = self.report("hardware/device-problems", "--json", **env)
        self.assertEqual(code, 3)
        rows = [(d["bus"], d["id"], d["name"]) for d in json.loads(out)["devices"]]
        self.assertEqual(rows, [("pci", "10ec:3333", "unknown"), ("usb", "046d:c31c", "Klavye")])


if __name__ == "__main__":
    unittest.main()
