"""Checks relative links in Markdown files and required headers in scripts/."""

from __future__ import annotations

import functools
import posixpath
import re
import subprocess
import sys
import urllib.parse
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

FENCE_OPEN_RE = re.compile(r"^( *)(`{3,}|~{3,})(.*)$")
INLINE_CODE_RE = re.compile(r"(`+)(?!`)(.*?)(?<!`)\1(?!`)")
INLINE_LINK_RE = re.compile(
    r"\]\(\s*(?:<([^>\n]+)>|([^\s<>()]+(?:\([^()\s]*\)[^\s<>()]*)*))"
    r"(?:\s+(?:\"[^\"\n]*\"|'[^'\n]*'|\([^)\n]*\)))?\s*\)"
)
REF_LINK_RE = re.compile(
    r"^[ \t]{0,3}\[(?!\^)([^\]]+)\]:[ \t]*(?:<([^>\n]+)>|(\S+))"
    r"(?:[ \t]+(?:\"[^\"\n]*\"|'[^'\n]*'|\([^)\n]*\)))?[ \t]*$",
    re.M,
)
HTML_ATTR_RE = re.compile(r"\b(?:href|src)\s*=\s*(?:\"([^\"]+)\"|'([^']+)')", re.I)
HTML_SRCSET_RE = re.compile(r"\bsrcset\s*=\s*(?:\"([^\"]+)\"|'([^']+)')", re.I)
URI_SCHEME_RE = re.compile(r"(?i)(?:[a-z][a-z0-9+.-]*:|//)")

HEADING_RE = re.compile(r"^#{1,6}[ \t]+(.+?)[ \t]*$", re.M)
CLOSING_HASH_RE = re.compile(r"[ \t]+#+[ \t]*$")
MD_INLINE_LINK_RE = re.compile(r"!?\[([^\]]*)\]\([^)]*\)")

REQUIRED_SCRIPT_HEADERS = ("Ders", "Rehber", "Kart")
SCRIPT_HEADER_RE = re.compile(r"^#?\s*(Ders|Rehber|Kart)\s*:\s*(\S+)", re.M)


def git_ls_files(*patterns: str) -> list[str]:
    cmd = ["git", "ls-files", "-z", *patterns]
    result = subprocess.run(
        cmd,
        cwd=REPO_ROOT,
        capture_output=True,
        check=True,
    )
    return [p for p in result.stdout.decode("utf-8").split("\0") if p]


def strip_fenced_blocks(text: str) -> str:
    kept: list[str] = []
    in_fence = False
    close_re: re.Pattern[str] | None = None

    for line in text.splitlines():
        if not in_fence:
            match = FENCE_OPEN_RE.match(line)
            if match:
                _, marker, info = match.groups()
                if marker[0] == "`" and "`" in info:
                    kept.append(line)
                    continue
                in_fence = True
                close_re = re.compile(
                    rf"^ *{re.escape(marker[0])}{{{len(marker)},}}[ \t]*$"
                )
            else:
                kept.append(line)
        else:
            assert close_re is not None
            if close_re.match(line):
                in_fence = False

    return "\n".join(kept)


@functools.lru_cache(maxsize=None)
def anchors(path: Path) -> frozenset[str]:
    text = strip_fenced_blocks(path.read_text(encoding="utf-8"))
    found: set[str] = set()
    counts: dict[str, int] = {}

    for match in HEADING_RE.finditer(text):
        title = CLOSING_HASH_RE.sub("", match.group(1))
        title = MD_INLINE_LINK_RE.sub(r"\1", title)
        slug = re.sub(
            r"[^\w\- ]", "", title.strip().replace("İ", "i").lower()
        ).replace(" ", "-")
        count = counts.get(slug, 0)
        counts[slug] = count + 1
        found.add(slug if count == 0 else f"{slug}-{count}")

    return frozenset(found)


def extract_links(text: str) -> list[str]:
    cleaned = strip_fenced_blocks(text)
    cleaned = INLINE_CODE_RE.sub("code", cleaned)
    links: list[str] = []

    for match in INLINE_LINK_RE.finditer(cleaned):
        links.append(match.group(1) or match.group(2))
    for match in REF_LINK_RE.finditer(cleaned):
        links.append(match.group(2) or match.group(3))
    for match in HTML_ATTR_RE.finditer(cleaned):
        links.append(match.group(1) or match.group(2))
    for match in HTML_SRCSET_RE.finditer(cleaned):
        raw_value = match.group(1) or match.group(2)
        for entry in raw_value.split(","):
            tokens = entry.strip().split()
            if tokens:
                links.append(tokens[0])

    return links


def resolve_repo_target(
    base_dir: str,
    raw_target: str,
    tracked_files: set[str],
) -> tuple[str | None, str | None]:
    if raw_target.startswith("/") or "\\" in raw_target:
        return None, "must be a repo-relative POSIX path"
    joined = posixpath.join(base_dir, raw_target) if base_dir else raw_target
    normalized = posixpath.normpath(joined)
    if normalized == ".." or normalized.startswith("../"):
        return None, "path escapes repository root"
    if normalized == "." or (REPO_ROOT / normalized).is_dir():
        return None, "directory target is not allowed"
    if normalized not in tracked_files:
        return None, "target not found"
    return normalized, None


def main() -> int:
    tracked_files = set(git_ls_files())
    checked_files = git_ls_files("*.md", "*.sh", "*.ps1")
    broken: list[str] = []

    for file_posix in checked_files:
        file_path = REPO_ROOT / file_posix
        if not file_path.is_file():
            broken.append(f"{file_posix}: tracked file missing on disk")
            continue

        text = file_path.read_text(encoding="utf-8")

        if file_path.suffix != ".md":
            # Enforce Ders/Rehber/Kart headers only under scripts/ (exclude templates/).
            if Path(file_posix).parts[0] != "scripts":
                continue
            headers = SCRIPT_HEADER_RE.findall(text)
            seen = {key for key, _ in headers}
            for required in REQUIRED_SCRIPT_HEADERS:
                if required not in seen:
                    broken.append(f"{file_posix}: missing '{required}:' header")
            for key, target in headers:
                _, reason = resolve_repo_target("", target, tracked_files)
                if reason:
                    broken.append(f"{file_posix}: {key}: {target} ({reason})")
            continue

        base_dir = posixpath.dirname(file_posix)
        for link in extract_links(text):
            if URI_SCHEME_RE.match(link):
                continue
            target, _, anchor = link.partition("#")
            target, _, _ = target.partition("?")
            target = urllib.parse.unquote(target)
            anchor = urllib.parse.unquote(anchor)

            if target:
                resolved, reason = resolve_repo_target(base_dir, target, tracked_files)
                if reason or resolved is None:
                    broken.append(f"{file_posix}: {link} ({reason})")
                    continue
                target_path = REPO_ROOT / resolved
            else:
                target_path = file_path

            if anchor and target_path.suffix == ".md" and anchor not in anchors(target_path):
                broken.append(f"{file_posix}: {link} (heading not found)")

    print("\n".join(broken) or f"{len(checked_files)} files, all links work.")
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
