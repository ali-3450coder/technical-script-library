"""Checks lesson structure, order, freshness and code block syntax.

--age  also fails when a lesson was not reviewed for a year (used by the monthly run).
"""
import datetime
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SECTIONS = ["Neden önemli?", "Hız kazandıran kullanım", "Sık karşılaşılan sorunlar", "Kendini dene"]
MAX_AGE = 365
errors, stale = [], []
lessons = sorted(Path("lessons").glob("*/*.md"), key=lambda p: p.name)
index = {name: Path(name).read_text(encoding="utf-8") for name in ("MAP.md", "README.md")}
blocks = {"bash": [], "powershell": []}

for i, path in enumerate(lessons):
    text = path.read_text(encoding="utf-8")
    name = path.as_posix()

    def fail(message):
        errors.append(f"{name}: {message}")

    number = path.name[:2]
    if int(number) != i + 1:
        fail(f"expected lesson number {i + 1:02d}")
    if not re.search(rf"^# {number}\. \S", text, re.M):
        fail("title must start with the lesson number")
    if not re.search(r"^durum: hazır$", text, re.M):
        fail("durum is not 'hazır'")
    date = re.search(r"^guncelleme: (\d{4}-\d{2}-\d{2})$", text, re.M)
    if not date:
        fail("guncelleme date is missing")
    elif (datetime.date.today() - datetime.date.fromisoformat(date[1])).days > MAX_AGE:
        stale.append(f"{name}: last reviewed on {date[1]}")
    for section in SECTIONS:
        if f"\n## {section}\n" not in text:
            fail(f"section '{section}' is missing")
    for label, other in (("Önceki", i - 1), ("Sonraki", i + 1)):
        if 0 <= other < len(lessons):
            link = re.search(rf"^- \*\*{label}:\*\* \[[^\]]+\]\(([^)]+)\)", text, re.M)
            target = os.path.normpath(path.parent / link[1]) if link else ""
            if target != os.path.normpath(lessons[other]):
                fail(f"'{label}' must link to {lessons[other].name}")
    for page, content in index.items():
        if name not in content:
            fail(f"not listed in {page}")
    if len(re.findall(r"^ *```", text, re.M)) % 2:
        fail("a code block is not closed")
    for match in re.finditer(r"^( *)```(\w*)\n(.*?)^ *```", text, re.M | re.S):
        indent, language, code = match.groups()
        line = text[:match.start()].count("\n") + 1
        if not language:
            fail(f"line {line}: code block has no language")
        if language in blocks:
            code = re.sub(rf"^{indent}", "", code, flags=re.M)
            blocks[language].append((f"{name}:{line}", code))

for where, code in blocks["bash"]:
    result = subprocess.run(["bash", "-n"], input=code.encode(), capture_output=True)
    if result.returncode:
        errors.append(f"{where}: {result.stderr.decode(errors='replace').strip()}")

shell = shutil.which("pwsh") or shutil.which("powershell")
if shell:
    with tempfile.TemporaryDirectory() as folder:
        for number, (_, code) in enumerate(blocks["powershell"]):
            Path(folder, f"{number}.ps1").write_text(code, encoding="utf-8-sig")
        script = (
            "Get-ChildItem -LiteralPath $env:BLOCKS -Filter *.ps1 | ForEach-Object { $e = $null; "
            "[void][Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$e); "
            "foreach ($x in $e) { $_.BaseName + '|' + $x.Message } }")
        result = subprocess.run([shell, "-NoProfile", "-Command", script], capture_output=True,
                                env={**os.environ, "BLOCKS": folder})
        if result.returncode:
            errors.append("PowerShell check failed: " + result.stderr.decode(errors="replace"))
        for row in result.stdout.decode(errors="replace").splitlines():
            number, _, message = row.partition("|")
            errors.append(f"{blocks['powershell'][int(number)][0]}: {message}")

for row in stale:
    print(f"::warning::{row}")
if errors or (stale and "--age" in sys.argv):
    print("\n".join(errors) or "Some lessons need a review.")
    sys.exit(1)
total = sum(len(rows) for rows in blocks.values())
print(f"{len(lessons)} lessons and {total} code blocks are fine" + ("." if shell else " (PowerShell not found, skipped)."))
