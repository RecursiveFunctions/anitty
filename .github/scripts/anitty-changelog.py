#!/usr/bin/env python3
"""Enforce and stamp Anitty CHANGELOG.md and README.md Recent Changes."""

from __future__ import annotations

import argparse
import datetime as dt
import pathlib
import re
import sys

MAX_SECTION_CHARS = 2000
SECTION_RE = re.compile(r"^##\s+(.+?)\s*$", re.MULTILINE)
STAMPED_HEADING_RE = re.compile(r"^\[([^\]]+)\]\s*-\s*(\d{4}-\d{2}-\d{2})$")
RELEASE_LINE_RE = re.compile(r"^Release:\s*\[`([^`]+)`\]\(([^)]+)\)\.?\s*$")


def parse_changelog(text: str) -> tuple[str, list[dict[str, str]]]:
    matches = list(SECTION_RE.finditer(text))
    if not matches:
        return text, []
    preamble = text[: matches[0].start()]
    sections: list[dict[str, str]] = []
    for idx, m in enumerate(matches):
        start = m.end()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(text)
        sections.append({
            "heading": m.group(1).strip(),
            "body": text[start:end].strip(),
        })
    return preamble, sections


def render_changelog(preamble: str, sections: list[dict[str, str]]) -> str:
    parts = [preamble.rstrip()]
    for s in sections:
        heading = f"## {s['heading']}"
        body = s["body"].strip()
        if body:
            parts.append(f"{heading}\n\n{body}")
        else:
            parts.append(heading)
    return "\n\n".join(parts) + "\n"


def is_unreleased(heading: str) -> bool:
    return bool(re.match(r"^\[?Unreleased\]?$", heading, re.IGNORECASE))


def format_display_date(iso_date: str) -> str:
    d = dt.date.fromisoformat(iso_date)
    return f"{d.strftime('%b')} {d.day}, {d.year}"


def extract_bullets(body: str) -> list[str]:
    bullets: list[str] = []
    for line in body.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("###") or RELEASE_LINE_RE.match(stripped):
            continue
        if stripped.startswith("- ") or stripped.startswith("* "):
            bullets.append("- " + stripped[2:].strip())
    return bullets


def extract_release_link(body: str, version: str, repo: str) -> tuple[str, str]:
    for line in body.splitlines():
        m = RELEASE_LINE_RE.match(line.strip())
        if m:
            tag = m.group(1)
            url = m.group(2)
            label = tag if tag.startswith("v") else version
            return label, url
    tag = f"v{version}" if not version.startswith("v") else version
    return tag, f"https://github.com/{repo}/releases/tag/{tag}"


def cmd_check(changelog_path: pathlib.Path) -> int:
    if not changelog_path.exists():
        print(f"ERROR: {changelog_path} not found.", file=sys.stderr)
        return 1

    _, sections = parse_changelog(changelog_path.read_text(encoding="utf-8"))
    unreleased = next((s for s in sections if is_unreleased(s["heading"])), None)
    if unreleased is None:
        print(
            "ERROR: CHANGELOG.md is missing a '## [Unreleased]' section.",
            file=sys.stderr,
        )
        return 1

    body = unreleased["body"].strip()
    bullets = extract_bullets(body)
    if not bullets:
        print(
            "ERROR: Code changes require user-facing release notes under '## [Unreleased]' in CHANGELOG.md.",
            file=sys.stderr,
        )
        return 1

    if len(body) > MAX_SECTION_CHARS:
        print(
            f"ERROR: CHANGELOG.md [Unreleased] section is {len(body)} chars (limit: {MAX_SECTION_CHARS}).",
            file=sys.stderr,
        )
        return 1

    print(f"CHANGELOG.md [Unreleased] OK ({len(bullets)} item(s), {len(body)} chars).")
    return 0


def sync_readme_recent_changes(
    readme_path: pathlib.Path,
    sections: list[dict[str, str]],
    repo: str,
) -> bool:
    if not readme_path.exists():
        return False

    stamped: list[tuple[str, str, str]] = []
    for s in sections:
        m = STAMPED_HEADING_RE.match(s["heading"])
        if m and extract_bullets(s["body"]):
            stamped.append((m.group(1), m.group(2), s["body"]))
        if len(stamped) == 2:
            break

    if not stamped:
        return False

    blocks: list[str] = []
    for idx, (version, iso_date, body) in enumerate(stamped):
        label, url = extract_release_link(body, version, repo)
        date_str = format_display_date(iso_date)
        prefix = "" if idx == 0 else "Previous: "
        bullets = "\n".join(extract_bullets(body))
        blocks.append(f"{prefix}[`{label}`]({url}) ({date_str}):\n\n{bullets}")

    replacement = (
        "## Recent Changes\n\n"
        + "\n\n".join(blocks)
        + "\n\nFull history: [`CHANGELOG.md`](CHANGELOG.md)."
    )

    readme_text = readme_path.read_text(encoding="utf-8")
    pattern = re.compile(
        r"^## Recent Changes\n.*?^Full history:\s*\[`CHANGELOG\.md`\]\(CHANGELOG\.md\)\.$",
        re.MULTILINE | re.DOTALL,
    )
    new_text, count = pattern.subn(replacement, readme_text, count=1)
    if count != 1:
        print(
            "WARNING: Could not locate '## Recent Changes' block in README.md; skipping README update.",
            file=sys.stderr,
        )
        return False

    if new_text != readme_text:
        readme_path.write_text(new_text, encoding="utf-8")
        return True
    return False


def cmd_stamp(
    changelog_path: pathlib.Path,
    readme_path: pathlib.Path,
    version: str,
    tag: str,
    iso_date: str,
    repo: str,
) -> int:
    if not changelog_path.exists():
        print(f"ERROR: {changelog_path} not found.", file=sys.stderr)
        return 1

    version_clean = version.lstrip("vV")
    tag_clean = tag or f"v{version_clean}"

    text = changelog_path.read_text(encoding="utf-8")
    preamble, sections = parse_changelog(text)

    already_stamped = any(
        (m := STAMPED_HEADING_RE.match(s["heading"])) and m.group(1) == version_clean
        for s in sections
    )

    if not already_stamped:
        unreleased_idx = next(
            (i for i, s in enumerate(sections) if is_unreleased(s["heading"])),
            None,
        )
        if unreleased_idx is not None and sections[unreleased_idx]["body"].strip():
            body = sections[unreleased_idx]["body"].strip()
            release_line = (
                f"Release: [`{tag_clean}`](https://github.com/{repo}/releases/tag/{tag_clean})."
            )
            sections[unreleased_idx]["body"] = ""
            sections.insert(
                unreleased_idx + 1,
                {
                    "heading": f"[{version_clean}] - {iso_date}",
                    "body": f"{release_line}\n\n{body}",
                },
            )
            new_changelog = render_changelog(preamble, sections)
            if new_changelog != text:
                changelog_path.write_text(new_changelog, encoding="utf-8")
                print(f"Stamped [{version_clean}] - {iso_date} in {changelog_path}.")
        else:
            print(
                f"No [Unreleased] entries to stamp for {version_clean}; leaving {changelog_path} unchanged."
            )
    else:
        print(f"Version [{version_clean}] already stamped in {changelog_path}.")

    if sync_readme_recent_changes(readme_path, sections, repo):
        print(f"Updated Recent Changes in {readme_path}.")
    else:
        print(f"{readme_path} Recent Changes already up to date.")
    return 0


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_check = sub.add_parser("check", help="Verify CHANGELOG.md has [Unreleased] notes")
    p_check.add_argument("--changelog", type=pathlib.Path, default=pathlib.Path("CHANGELOG.md"))

    p_stamp = sub.add_parser("stamp", help="Stamp [Unreleased] into a release and sync README.md")
    p_stamp.add_argument("--version", required=True)
    p_stamp.add_argument("--tag", default="")
    p_stamp.add_argument(
        "--date",
        default=dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d"),
    )
    p_stamp.add_argument("--repo", default="RecursiveFunctions/anitty")
    p_stamp.add_argument("--changelog", type=pathlib.Path, default=pathlib.Path("CHANGELOG.md"))
    p_stamp.add_argument("--readme", type=pathlib.Path, default=pathlib.Path("README.md"))

    args = parser.parse_args(argv)
    if args.cmd == "check":
        return cmd_check(args.changelog)
    return cmd_stamp(
        args.changelog,
        args.readme,
        args.version,
        args.tag,
        args.date,
        args.repo,
    )


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
