"""Checks lesson structure, order, freshness, and Markdown code block syntax.

Use --age to also fail when a lesson has not been reviewed within MAX_AGE days.
"""

from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
SECTIONS = [
    "Neden önemli?",
    "Hız kazandıran kullanım",
    "Sık karşılaşılan sorunlar",
    "Kendini dene",
]
MAX_AGE = 365

FRONTMATTER_RE = re.compile(r"\A---\n(.*?)\n---(?:\n|\Z)", re.S)
LESSON_NUM_RE = re.compile(r"^(\d+)-")
FENCE_OPEN_RE = re.compile(r"^( *)(`{3,}|~{3,})(.*)$")

LANG_BUCKET = {
    "bash": "bash",
    "sh": "bash",
    "powershell": "powershell",
    "ps1": "powershell",
    "pwsh": "powershell",
    "json": "json",
}


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Check lesson structure, freshness, and Markdown code block syntax."
    )
    parser.add_argument(
        "--age",
        action="store_true",
        help=f"Fail if any lesson has not been reviewed in the last {MAX_AGE} days.",
    )
    return parser.parse_args(argv)


def extract_fenced_blocks(text: str) -> tuple[list[tuple[int, str, str]], int | None]:
    """Parse fenced code blocks with a line-by-line state machine.

    Returns (blocks, unclosed_start_line), where each block is
    (start_line, normalized_language, dedented_code).
    """
    blocks: list[tuple[int, str, str]] = []
    in_fence = False
    close_re: re.Pattern[str] | None = None
    indent_len = 0
    dedent_re: re.Pattern[str] | None = None
    language = ""
    start_line = 0
    body: list[str] = []

    for lineno, line in enumerate(text.splitlines(), 1):
        if not in_fence:
            match = FENCE_OPEN_RE.match(line)
            if match:
                indent, marker, info = match.groups()
                if marker[0] == "`" and "`" in info:
                    continue
                in_fence = True
                indent_len = len(indent)
                dedent_re = re.compile(rf"^ {{0,{indent_len}}}") if indent_len else None
                close_re = re.compile(
                    rf"^ *{re.escape(marker[0])}{{{len(marker)},}}[ \t]*$"
                )
                info_stripped = info.strip()
                language = info_stripped.split()[0].lower() if info_stripped else ""
                start_line = lineno
                body = []
        else:
            assert close_re is not None
            if close_re.match(line):
                if dedent_re is not None:
                    lines = [dedent_re.sub("", ln) for ln in body]
                else:
                    lines = body
                code = "\n".join(lines) + ("\n" if lines else "")
                blocks.append((start_line, language, code))
                in_fence = False
            else:
                body.append(line)

    return blocks, (start_line if in_fence else None)


def tracked_markdown_files() -> list[Path]:
    result = subprocess.run(
        ["git", "ls-files", "-z", "*.md"],
        cwd=REPO_ROOT,
        capture_output=True,
        check=True,
    )
    return [Path(p) for p in result.stdout.decode("utf-8").split("\0") if p]


def find_bash() -> str | None:
    candidates: list[str] = []
    if os.name == "nt":
        # Prefer Git Bash on Windows over the slow/stub WindowsApps WSL shim.
        for raw_path in (
            r"C:\Program Files\Git\bin\bash.exe",
            r"C:\Program Files\Git\usr\bin\bash.exe",
            os.path.expandvars(r"%ProgramFiles%\Git\bin\bash.exe"),
            os.path.expandvars(r"%ProgramFiles%\Git\usr\bin\bash.exe"),
        ):
            if raw_path not in candidates and Path(raw_path).is_file():
                candidates.append(raw_path)
    which_bash = shutil.which("bash")
    if which_bash and which_bash not in candidates:
        candidates.append(which_bash)
    for cand in candidates:
        try:
            proc = subprocess.run(
                [cand, "--version"],
                capture_output=True,
                timeout=5,
            )
        except (OSError, subprocess.SubprocessError):
            continue
        if proc.returncode == 0:
            return cand
    return None


def find_powershell_candidates() -> list[str]:
    found: list[str] = []
    for name in ("pwsh", "powershell"):
        cand = shutil.which(name)
        if cand and cand not in found:
            found.append(cand)
    return found


def _tempdir() -> tempfile.TemporaryDirectory[str]:
    if sys.version_info >= (3, 10):
        return tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
    return tempfile.TemporaryDirectory()


def check_bash_blocks(
    bash_blocks: list[tuple[str, str]],
    errors: list[str],
    is_ci: bool,
) -> bool:
    if not bash_blocks:
        return True
    bash_bin = find_bash()
    if not bash_bin:
        if is_ci:
            errors.append("bash not found in CI environment")
        else:
            print("::warning::bash not found, skipped Bash syntax checks.")
        return False

    with _tempdir() as folder:
        # Fast path: syntax-check all blocks in a single bash -n process (~50 ms).
        combined = "".join(
            f"__tsl_block_{idx}() {{\n:\n{code}\n\n}}\n"
            for idx, (_, code) in enumerate(bash_blocks)
        )
        Path(folder, "_all.sh").write_text(combined, encoding="utf-8", newline="\n")
        try:
            fast = subprocess.run(
                [bash_bin, "-n", "_all.sh"],
                cwd=folder,
                capture_output=True,
            )
        except OSError as exc:
            errors.append(f"Bash batch check failed to run: {exc}")
            return False

        if fast.returncode == 0:
            return True

        # Slow path (only on syntax failure): isolate every failing block accurately.
        for idx, (_, code) in enumerate(bash_blocks):
            Path(folder, f"{idx}.sh").write_text(code, encoding="utf-8", newline="\n")
        batch_script = (
            'for f in [0-9]*.sh; do\n'
            '  [ -e "$f" ] || continue\n'
            '  if ! err=$("$BASH" -n "$f" 2>&1); then\n'
            '    printf "%s\\0%s\\0" "${f%.sh}" "$err"\n'
            '  fi\n'
            'done\n'
        )
        try:
            result = subprocess.run(
                [bash_bin, "-s"],
                cwd=folder,
                input=batch_script.encode("utf-8"),
                capture_output=True,
            )
        except OSError as exc:
            errors.append(f"Bash batch check failed to run: {exc}")
            return False

        if result.returncode:
            stderr = result.stderr.decode("utf-8", errors="replace").strip()
            errors.append(f"Bash batch check failed: {stderr}")
            return True

        parts = result.stdout.split(b"\0")
        for j in range(0, len(parts) - 1, 2):
            idx_str = parts[j].decode("utf-8", errors="replace").strip()
            msg = parts[j + 1].decode("utf-8", errors="replace").strip()
            if idx_str.isdigit() and int(idx_str) < len(bash_blocks):
                idx_num = int(idx_str)
                prefix = f"{idx_num}.sh: "
                if msg.startswith(prefix):
                    msg = msg[len(prefix):]
                errors.append(f"{bash_blocks[idx_num][0]}: {msg}")
            elif idx_str or msg:
                errors.append(f"Bash batch check unexpected output: {idx_str} {msg}".strip())
    return True


def check_powershell_blocks(
    ps_blocks: list[tuple[str, str]],
    errors: list[str],
    is_ci: bool,
) -> bool:
    if not ps_blocks:
        return True
    candidates = find_powershell_candidates()
    if not candidates:
        if is_ci:
            errors.append("PowerShell not found in CI environment")
        else:
            print("::warning::PowerShell not found, skipped PowerShell syntax checks.")
        return False

    ps_script = (
        "[Console]::OutputEncoding = [System.Text.Encoding]::UTF8; "
        "$out = [System.Collections.Generic.List[object]]::new(); "
        "Get-ChildItem -LiteralPath $env:BLOCKS -Filter *.ps1 | ForEach-Object { "
        "$e = $null; "
        "[void][Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$e); "
        "foreach ($x in $e) { "
        "$out.Add([pscustomobject]@{ id = [int]$_.BaseName; message = $x.Message }) "
        "} }; "
        "if ($out.Count -gt 0) { ConvertTo-Json -InputObject $out.ToArray() -Compress } else { '[]' }"
    )

    with _tempdir() as folder:
        # Keep UTF-8 with BOM for Markdown PowerShell snippets so PS 5.1 does not
        # misread Turkish punctuation under the ANSI fallback lexer.
        for idx, (_, code) in enumerate(ps_blocks):
            Path(folder, f"{idx}.ps1").write_text(code, encoding="utf-8-sig")

        result: subprocess.CompletedProcess[bytes] | None = None
        for shell in candidates:
            try:
                result = subprocess.run(
                    [shell, "-NoProfile", "-Command", ps_script],
                    capture_output=True,
                    env={**os.environ, "BLOCKS": folder},
                )
                break
            except OSError:
                continue

        if result is None:
            if is_ci:
                errors.append("PowerShell failed to launch in CI environment")
            else:
                print("::warning::PowerShell failed to launch, skipped PowerShell syntax checks.")
            return False

        if result.returncode:
            stderr = result.stderr.decode("utf-8", errors="replace").strip()
            errors.append(f"PowerShell check failed: {stderr}")
            return True

        raw_stdout = result.stdout.decode("utf-8", errors="replace").strip()
        if not raw_stdout:
            return True
        try:
            parsed = json.loads(raw_stdout)
        except json.JSONDecodeError as exc:
            errors.append(f"PowerShell check returned invalid JSON ({exc}): {raw_stdout}")
            return True

        if isinstance(parsed, dict):
            parsed = [parsed]
        for item in parsed:
            idx_num = int(item["id"])
            message = str(item["message"]).strip()
            errors.append(f"{ps_blocks[idx_num][0]}: {message}")
    return True


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    errors: list[str] = []
    stale: list[tuple[str, str]] = []

    lessons = sorted((REPO_ROOT / "lessons").glob("*/*.md"), key=lambda p: p.name)
    index = {
        name: (REPO_ROOT / name).read_text(encoding="utf-8")
        for name in ("MAP.md", "README.md")
    }
    blocks: dict[str, list[tuple[str, str]]] = {
        "bash": [],
        "powershell": [],
        "json": [],
    }

    today = datetime.date.today()

    for i, path in enumerate(lessons):
        text = path.read_text(encoding="utf-8")
        name = path.relative_to(REPO_ROOT).as_posix()

        def fail(message: str) -> None:
            errors.append(f"{name}: {message}")

        num_match = LESSON_NUM_RE.match(path.name)
        if not num_match:
            fail(f"filename must start with lesson number {i + 1:02d}-")
        else:
            number = num_match.group(1)
            if int(number) != i + 1:
                fail(f"expected lesson number {i + 1:02d}")
            if not re.search(rf"^# {re.escape(number)}\. \S", text, re.M):
                fail("title must start with the lesson number")

        fm_match = FRONTMATTER_RE.match(text)
        if not fm_match:
            fail("YAML frontmatter block is missing")
        else:
            fm = fm_match.group(1)
            if not re.search(r"^durum:[ \t]*hazır[ \t]*$", fm, re.M):
                fail("durum is not 'hazır'")
            if not re.search(
                r"^tags:[ \t]*(?:(?!\[\s*\])\S.*|\n[ \t]*-[ \t]*\S.*)$", fm, re.M
            ):
                fail("tags are missing in frontmatter")
            date_match = re.search(r"^guncelleme:[ \t]*(\S+)[ \t]*$", fm, re.M)
            if not date_match:
                fail("guncelleme date is missing")
            else:
                raw_date = date_match.group(1)
                if not re.fullmatch(r"\d{4}-\d{2}-\d{2}", raw_date):
                    fail(f"guncelleme date is invalid: {raw_date}")
                else:
                    try:
                        reviewed = datetime.date.fromisoformat(raw_date)
                    except ValueError:
                        fail(f"guncelleme date is invalid: {raw_date}")
                    else:
                        delta = today - reviewed
                        if delta.days < -1:
                            fail(f"guncelleme date is in the future: {raw_date}")
                        elif delta.days > MAX_AGE:
                            stale.append((name, f"{name}: last reviewed on {raw_date}"))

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

        parsed_blocks, unclosed = extract_fenced_blocks(text)
        if unclosed is not None:
            fail(f"line {unclosed}: code block is not closed")
        for line, language, code in parsed_blocks:
            if not language:
                fail(f"line {line}: code block has no language")
            bucket = LANG_BUCKET.get(language)
            if bucket:
                blocks[bucket].append((f"{name}:{line}", code))

    non_lesson_docs = [
        rel_path
        for rel_path in tracked_markdown_files()
        if rel_path.parts[0] not in ("lessons", "templates")
    ]
    for rel_path in non_lesson_docs:
        full_path = REPO_ROOT / rel_path
        if not full_path.is_file():
            continue
        doc_name = rel_path.as_posix()
        text = full_path.read_text(encoding="utf-8")
        parsed_blocks, unclosed = extract_fenced_blocks(text)
        if unclosed is not None:
            errors.append(f"{doc_name}: line {unclosed}: code block is not closed")
        for line, language, code in parsed_blocks:
            bucket = LANG_BUCKET.get(language)
            if bucket:
                blocks[bucket].append((f"{doc_name}:{line}", code))

    for where, code in blocks["json"]:
        try:
            json.loads(code)
        except json.JSONDecodeError as exc:
            errors.append(
                f"{where}: invalid JSON ({exc.msg} at line {exc.lineno}, col {exc.colno})"
            )

    is_ci = bool(os.environ.get("CI"))
    bash_checked = check_bash_blocks(blocks["bash"], errors, is_ci)
    ps_checked = check_powershell_blocks(blocks["powershell"], errors, is_ci)

    for file_name, row in stale:
        print(f"::warning file={file_name}::{row}")

    if errors or (stale and args.age):
        print("\n".join(errors) or "Some lessons need a review.")
        return 1

    skipped = []
    if not bash_checked:
        skipped.append("Bash")
    if not ps_checked:
        skipped.append("PowerShell")
    suffix = f" ({', '.join(skipped)} not found, skipped)." if skipped else "."
    total = sum(len(rows) for rows in blocks.values())
    print(
        f"{len(lessons)} lessons, {len(non_lesson_docs)} docs, and {total} code blocks are fine{suffix}"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
