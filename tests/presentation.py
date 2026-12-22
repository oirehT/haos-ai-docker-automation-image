"""Verify that Home Assistant can read the app icon and changelog."""

from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parent.parent
DESKTOP = ROOT / "desktop"

config_text = (DESKTOP / "config.yaml").read_text(encoding="utf-8")
version_match = re.search(
    r'^version: "([0-9]+\.[0-9]+\.[0-9]+)"$', config_text, re.MULTILINE
)
assert version_match is not None, "Could not find app version in desktop/config.yaml"
version = version_match.group(1)

icon_path = DESKTOP / "icon.png"
assert icon_path.is_file() and not icon_path.is_symlink(), "desktop/icon.png must be a regular file"
icon_bytes = icon_path.read_bytes()
assert icon_bytes[:8] == b"\x89PNG\r\n\x1a\n", "desktop/icon.png is not a valid PNG file"
assert icon_bytes[12:16] == b"IHDR", "desktop/icon.png is missing an IHDR chunk"
width, height = struct.unpack(">II", icon_bytes[16:24])
assert width == height and width >= 128, f"desktop/icon.png must be square and at least 128x128, got {width}x{height}"

changelog_path = DESKTOP / "CHANGELOG.md"
assert changelog_path.is_file() and not changelog_path.is_symlink(), "desktop/CHANGELOG.md must be a regular file"
changelog = changelog_path.read_text(encoding="utf-8")
assert changelog.endswith("\n"), "desktop/CHANGELOG.md must end with a newline"

headings = re.findall(r"^## (.+)$", changelog, re.MULTILINE)
assert headings, "desktop/CHANGELOG.md must contain at least one version heading"
for heading in headings:
    assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", heading), (
        f"Changelog heading '## {heading}' must contain only the bare version number for Home Assistant"
    )
assert headings[0] == version, (
    f"Top changelog heading '{headings[0]}' does not match desktop/config.yaml version '{version}'"
)

# Match Home Assistant Core's hassio update entity release-notes extraction.
previous = headings[1] if len(headings) > 1 else "0.0.0"
pattern = re.compile(
    rf"^#* {re.escape(version)}\n"
    rf"(?:^(?!#* {re.escape(previous)}).*\n)*",
    re.MULTILINE,
)
notes_match = pattern.search(changelog)
assert notes_match is not None, f"Home Assistant release-notes regex failed for version {version}"
notes = notes_match.group(0)
assert notes.startswith(f"## {version}\n"), "Extracted release notes did not start with the latest heading"
assert f"## {previous}" not in notes, "Extracted release notes bled into the previous version"
assert any(line.startswith("- ") for line in notes.splitlines()[1:]), (
    f"Release notes for {version} must include at least one list item"
)

print(f"Presentation checks passed: desktop/icon.png ({width}x{height}) and desktop/CHANGELOG.md ({version}).")
