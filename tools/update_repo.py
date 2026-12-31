#!/usr/bin/env python3
"""Regenerate the Cydia repo index from debs/*.deb.

Writes Packages, Packages.gz, Packages.bz2, the hash sections of Release
and the package list in index.html. Standard library only.

    python3 tools/update_repo.py
"""
import bz2
import gzip
import hashlib
import html
import io
import re
import sys
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEBS = ROOT / "debs"
RELEASE = ROOT / "Release"
INDEX = ROOT / "index.html"

HASH_FIELDS = ("MD5Sum", "SHA1", "SHA256", "SHA512")
INDEX_START = "<!-- packages:start -->"
INDEX_END = "<!-- packages:end -->"


def read_ar(data):
    """Yield (name, body) for each member of an ar archive."""
    if not data.startswith(b"!<arch>\n"):
        raise ValueError("not an ar archive")
    pos = 8
    while pos + 60 <= len(data):
        header = data[pos:pos + 60]
        name = header[:16].decode("ascii", "replace").strip()
        size = int(header[48:58].decode("ascii").strip())
        body = data[pos + 60:pos + 60 + size]
        if name.startswith("#1/"):  # BSD ar: name is stored at the start of the body
            length = int(name[3:])
            name = body[:length].rstrip(b"\0").decode("ascii", "replace")
            body = body[length:]
        elif name.endswith("/"):
            name = name[:-1]
        yield name, body
        pos += 60 + size + (size & 1)


def read_control(path):
    """Return the control file text from a .deb (ar + control.tar.*)."""
    tar_data = None
    for name, body in read_ar(path.read_bytes()):
        if name.startswith("control.tar"):
            tar_data = body
    if tar_data is None:
        raise ValueError("no control.tar member")
    with tarfile.open(fileobj=io.BytesIO(tar_data), mode="r:*") as tar:
        for member in tar.getmembers():
            if member.name.lstrip("./") == "control":
                return tar.extractfile(member).read().decode("utf-8", "replace")
    raise ValueError("no control file")


def parse_control(text):
    """Parse a deb control file into an ordered list of (key, value) pairs."""
    fields = []
    for line in text.splitlines():
        if not line.strip():
            break
        if line[0] in " \t" and fields:
            key, value = fields[-1]
            fields[-1] = (key, value + "\n" + line)
        elif ":" in line:
            key, value = line.split(":", 1)
            fields.append((key.strip(), value.strip()))
    return fields


def stanza(path):
    """Build the Packages stanza for one .deb; returns (text, {key: value})."""
    fields = parse_control(read_control(path))
    data = path.read_bytes()
    present = {key.lower() for key, _ in fields}
    extra = [
        ("Filename", "./debs/" + path.name),
        ("Size", str(len(data))),
        ("MD5sum", hashlib.md5(data).hexdigest()),
        ("SHA1", hashlib.sha1(data).hexdigest()),
        ("SHA256", hashlib.sha256(data).hexdigest()),
    ]
    for key, value in extra:
        if key.lower() not in present:
            fields.append((key, value))
    text = "\n".join(f"{key}: {value}" for key, value in fields) + "\n"
    return text, {key: value for key, value in fields}


def update_release(files):
    """Rewrite Release, keeping the hand-written header and replacing hashes."""
    header = []
    if RELEASE.exists():
        for line in RELEASE.read_text().splitlines():
            if line.split(":", 1)[0].strip() in HASH_FIELDS:
                break
            header.append(line)
    while header and not header[-1].strip():
        header.pop()
    lines = list(header)
    for field, algo in (
        ("MD5Sum", hashlib.md5),
        ("SHA1", hashlib.sha1),
        ("SHA256", hashlib.sha256),
        ("SHA512", hashlib.sha512),
    ):
        lines.append(f"{field}:")
        for name, data in files.items():
            lines.append(f" {algo(data).hexdigest()} {len(data)} {name}")
    RELEASE.write_text("\n".join(lines) + "\n")


def update_index(entries):
    """Replace the package list in index.html between the markers."""
    if not INDEX.exists():
        return
    page = INDEX.read_text()
    if INDEX_START not in page or INDEX_END not in page:
        return
    if not entries:
        body = '<div><div><label class="lower">No packages yet.</label></div></div>'
    else:
        items = []
        for fields in entries:
            name = html.escape(fields.get("Name", fields.get("Package", "")))
            version = html.escape(fields.get("Version", ""))
            desc = html.escape(fields.get("Description", "").split("\n", 1)[0].strip())
            items.append(
                f'<div><div><label>{name}</label><label class="detail">{version}</label>'
                f'<label class="lower">{desc}</label></div></div>'
            )
        body = "\n".join(items)
    pattern = re.escape(INDEX_START) + r".*?" + re.escape(INDEX_END)
    page = re.sub(pattern, lambda m: f"{INDEX_START}\n{body}\n{INDEX_END}", page, count=1, flags=re.S)
    INDEX.write_text(page)


def main():
    DEBS.mkdir(exist_ok=True)
    debs = sorted(p for p in DEBS.iterdir() if p.is_file() and p.suffix == ".deb")
    stanzas = []
    entries = []
    for deb in debs:
        try:
            text, fields = stanza(deb)
        except Exception as exc:
            sys.exit(f"{deb.name}: {exc}")
        stanzas.append(text)
        entries.append(fields)

    packages = "\n".join(stanzas).encode("utf-8")
    files = {
        "Packages": packages,
        "Packages.gz": gzip.compress(packages, mtime=0),
        "Packages.bz2": bz2.compress(packages),
    }
    for name, data in files.items():
        (ROOT / name).write_bytes(data)
    update_release(files)
    update_index(entries)
    print(f"{len(debs)} package(s)")


if __name__ == "__main__":
    main()
