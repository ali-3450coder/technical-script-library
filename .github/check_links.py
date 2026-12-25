"""Checks relative links in Markdown files and the page paths named in script headers."""
import re
import subprocess
import sys
from pathlib import Path

files = [Path(p) for p in subprocess.run(
    ["git", "ls-files", "-z", "*.md", "*.sh", "*.ps1"],
    capture_output=True, text=True, encoding="utf-8", check=True).stdout.split("\0") if p]
broken = []


def anchors(path):
    found = set()
    for title in re.findall(r"^#+ (.+)$", path.read_text(encoding="utf-8"), re.M):
        title = re.sub(r"[^\w\- ]", "", title.strip().replace("İ", "i").lower())
        found.add(title.replace(" ", "-"))
    return found


for file in files:
    text = file.read_text(encoding="utf-8")
    if file.suffix != ".md":
        for target in re.findall(r"^#?\s*(?:Ders|Rehber|Kart)\s*: (\S+)", text, re.M):
            if not Path(target).exists():
                broken.append(f"{file}: {target}")
        continue
    text = re.sub(r"^ *```.*?^ *```", "", text, flags=re.M | re.S)
    text = re.sub(r"`[^`\n]+`", "code", text)
    links = re.findall(r"\]\(([^)\s]+)\)", text) + re.findall(r'(?:href|src|srcset)="([^"]+)"', text)
    for link in links:
        if re.match(r"[a-z]+:", link):
            continue
        target, _, anchor = link.partition("#")
        path = file.parent / target if target else file
        if not path.exists():
            broken.append(f"{file}: {link}")
        elif anchor and path.suffix == ".md" and anchor not in anchors(path):
            broken.append(f"{file}: {link} (heading not found)")

print("\n".join(broken) or f"{len(files)} files, all links work.")
sys.exit(bool(broken))
