#!/usr/bin/env python3
"""Build the Anitty multi-page GitHub Pages site from site/, docs/, and CHANGELOG.md."""

from __future__ import annotations

import argparse
import html
import pathlib
import re
import shutil
import sys

REPO = "RecursiveFunctions/anitty"
REPO_URL = f"https://github.com/{REPO}"
BLOB_BASE = f"{REPO_URL}/blob/windows/"

NAV_GROUPS: list[tuple[str, list[tuple[str, str, str | None]]]] = [
    (
        "Getting Started",
        [
            ("Overview", "", "README.md"),
            ("Quickstart", "quickstart", "Quickstart.md"),
            ("Building from Source", "building-from-source", "Building-from-Source.md"),
            ("Release Notes", "release-notes", None),
        ],
    ),
    (
        "Configuration",
        [
            ("Configuration", "configuration", "Configuration.md"),
            ("Keybindings", "keybindings", "Keybindings.md"),
            ("Themes and Fonts", "themes-and-fonts", "Themes-and-Fonts.md"),
        ],
    ),
    (
        "Features",
        [
            ("Tabs and Splits", "tabs-and-splits", "Tabs-and-Splits.md"),
            ("Command Palette & Overlays", "command-palette-and-overlays", "Command-Palette-and-Overlays.md"),
            ("Shells, SSH, and CLI", "shells-ssh-and-cli", "Shells-SSH-and-CLI.md"),
            ("Windows Features & Runtime", "windows-features-and-runtime", "Windows-Features-and-Runtime.md"),
            ("Terminal Protocols", "terminal-protocols", "Terminal-Protocols.md"),
        ],
    ),
    (
        "Help",
        [
            ("Troubleshooting", "troubleshooting", "Troubleshooting.md"),
        ],
    ),
]

FILE_TO_SLUG: dict[str, str] = {
    fname: slug
    for _, items in NAV_GROUPS
    for _, slug, fname in items
    if fname is not None
}

FLAT_NAV: list[tuple[str, str, str | None]] = [
    item for _, items in NAV_GROUPS for item in items
]

SHARED_CSS = """:root {
  --bg: #0f0f11;
  --surface: #0b0e0b;
  --surface-elevated: #141914;
  --chrome: #1a221a;
  --border: #2c3a2c;
  --border-muted: #3c423c;
  --ink: #fbfbfe;
  --ink-muted: #98a298;
  --ink-dim: #6f7a6f;

  --green-950: #093d09;
  --green-900: #174d17;
  --green-800: #1c601c;
  --green-600: #33ad32;
  --green-400: #69ca68;
  --green-300: #87d486;
  --green-100: #c3eac3;

  --font-sans: 'IBM Plex Sans', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
  --font-mono: 'JetBrains Mono', ui-monospace, SFMono-Regular, Consolas, monospace;
}

*, *::before, *::after { box-sizing: border-box; }

html {
  background: var(--bg);
  color: var(--ink);
  font-family: var(--font-sans);
  -webkit-font-smoothing: antialiased;
  scroll-behavior: smooth;
}

body {
  margin: 0;
  min-height: 100svh;
  background: var(--bg);
  color: var(--ink);
  line-height: 1.6;
  display: flex;
  flex-direction: column;
}

a { color: var(--green-300); text-decoration: none; }
a:hover { color: var(--green-100); text-decoration: underline; text-underline-offset: 2px; }

.topbar {
  position: sticky;
  top: 0;
  z-index: 40;
  background: rgba(15, 15, 17, 0.92);
  backdrop-filter: blur(10px);
  border-bottom: 1px solid var(--border);
}

.topbar-inner {
  max-width: 1240px;
  margin: 0 auto;
  height: 58px;
  padding: 0 24px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
}

.brand {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  color: var(--ink);
  font-weight: 600;
  font-size: 16px;
  letter-spacing: -0.01em;
}
.brand:hover { text-decoration: none; color: var(--green-100); }
.brand img { width: 24px; height: 24px; border-radius: 5px; display: block; }

.topnav {
  display: flex;
  align-items: center;
  gap: 22px;
  font-size: 14px;
}
.topnav a { color: var(--ink-muted); font-weight: 500; }
.topnav a:hover, .topnav a.active { color: var(--green-100); text-decoration: none; }

/* Download page */
.dl-wrap {
  max-width: 960px;
  width: 100%;
  margin: 0 auto;
  padding: 56px 24px 80px;
  flex: 1;
}

.dl-hero {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 12px;
  margin-bottom: 44px;
}
.dl-hero img { width: 72px; height: 72px; border-radius: 14px; }
.dl-hero h1 { margin: 0; font-size: clamp(28px, 4vw, 38px); letter-spacing: -0.02em; }
.dl-version {
  font-family: var(--font-mono);
  font-size: 14px;
  color: var(--ink-muted);
}

.dl-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 20px;
  margin-bottom: 32px;
}

.card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 10px;
  padding: 24px;
  display: flex;
  flex-direction: column;
  gap: 14px;
}
.card h2, .card h3 { margin: 0; font-size: 18px; color: var(--ink); }
.card p { margin: 0; font-size: 14px; color: var(--ink-muted); }

.btn-row { display: flex; flex-wrap: wrap; gap: 10px; margin-top: 4px; }
.btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  padding: 9px 18px;
  min-height: 40px;
  border-radius: 6px;
  font-size: 14px;
  font-weight: 500;
  color: #f0f0f4;
  border: 1px solid var(--border-muted);
  background: transparent;
  transition: background-color 140ms ease, border-color 140ms ease;
}
.btn:hover { text-decoration: none; background: var(--surface-elevated); border-color: var(--green-600); color: var(--ink); }
.btn-primary { border-color: var(--green-600); background: var(--green-950); color: var(--green-100); }
.btn-primary:hover { background: var(--green-800); border-color: var(--green-300); color: var(--ink); }

/* Docs layout */
.docs-layout {
  max-width: 1240px;
  width: 100%;
  margin: 0 auto;
  padding: 0 24px;
  display: grid;
  grid-template-columns: 250px minmax(0, 1fr);
  gap: 44px;
  flex: 1;
}

.sidebar {
  padding: 28px 0 48px;
  border-right: 1px solid var(--border);
  padding-right: 20px;
}

.sidebar-group { margin-bottom: 22px; }
.sidebar-heading {
  font-family: var(--font-mono);
  font-size: 11px;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.08em;
  color: var(--green-400);
  margin: 0 0 8px;
}
.sidebar ul { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 2px; }
.sidebar a {
  display: block;
  padding: 6px 10px;
  border-radius: 6px;
  font-size: 14px;
  color: var(--ink-muted);
}
.sidebar a:hover { background: var(--surface-elevated); color: var(--ink); text-decoration: none; }
.sidebar a.active {
  background: var(--green-950);
  border: 1px solid var(--green-800);
  color: var(--green-100);
  font-weight: 500;
}

.doc-main {
  padding: 32px 0 64px;
  min-width: 0;
  max-width: 820px;
}

.doc-main h1 { margin: 0 0 18px; font-size: clamp(26px, 3.5vw, 34px); letter-spacing: -0.02em; line-height: 1.2; }
.doc-main h2 { margin: 36px 0 14px; padding-top: 16px; border-top: 1px solid var(--border); font-size: 21px; letter-spacing: -0.01em; }
.doc-main h3 { margin: 24px 0 10px; font-size: 17px; color: var(--green-100); }
.doc-main h4 { margin: 18px 0 8px; font-size: 15px; }
.doc-main p { margin: 0 0 14px; color: var(--ink-muted); font-size: 15px; }
.doc-main strong { color: var(--ink); }
.doc-main ul, .doc-main ol { margin: 0 0 16px; padding-left: 22px; color: var(--ink-muted); font-size: 15px; }
.doc-main li { margin-bottom: 6px; }
.doc-main hr { border: 0; border-top: 1px solid var(--border); margin: 28px 0; }

.doc-main code {
  font-family: var(--font-mono);
  font-size: 0.88em;
  background: var(--surface-elevated);
  border: 1px solid var(--border);
  color: var(--green-100);
  padding: 1px 6px;
  border-radius: 4px;
}

.doc-main pre, .card pre {
  position: relative;
  margin: 0 0 16px;
  padding: 14px 16px;
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 8px;
  overflow-x: auto;
}
.copy-btn {
  position: absolute;
  top: 8px;
  right: 8px;
  font-family: var(--font-mono);
  font-size: 11px;
  padding: 3px 8px;
  border-radius: 5px;
  border: 1px solid var(--border);
  background: var(--surface-elevated);
  color: var(--ink-muted);
  cursor: pointer;
}
.copy-btn:hover { border-color: var(--green-600); color: var(--green-100); }
.copy-btn:focus-visible { outline: 2px solid var(--green-300); outline-offset: 2px; }
.doc-main pre code, .card pre code {
  background: none;
  border: 0;
  padding: 0;
  font-size: 13px;
  color: var(--green-100);
  line-height: 1.55;
}

.doc-main img {
  max-width: 100%;
  height: auto;
  display: block;
  border-radius: 8px;
  border: 1px solid var(--border);
  margin: 14px 0;
}

.table-wrap { overflow-x: auto; margin: 0 0 18px; }
.doc-main table, .card table {
  width: 100%;
  border-collapse: collapse;
  font-size: 14px;
}
.doc-main th, .doc-main td, .card th, .card td {
  text-align: left;
  padding: 10px 12px;
  border-bottom: 1px solid var(--border);
  vertical-align: top;
}
.doc-main th, .card th {
  font-family: var(--font-mono);
  font-size: 12px;
  font-weight: 500;
  text-transform: uppercase;
  letter-spacing: 0.05em;
  color: var(--green-400);
  background: var(--surface);
}
.doc-main td, .card td { color: var(--ink-muted); }
.doc-main td img { margin: 4px 0; }

.callout {
  margin: 16px 0;
  padding: 14px 16px;
  border-radius: 8px;
  background: var(--surface);
  border: 1px solid var(--border);
  border-left: 3px solid var(--green-600);
}
.callout-warning { border-left-color: #e0af68; }
.callout-title {
  font-family: var(--font-mono);
  font-size: 12px;
  font-weight: 600;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  color: var(--green-300);
  margin-bottom: 6px;
}
.callout-warning .callout-title { color: #e0af68; }
.callout p:last-child { margin-bottom: 0; }

.doc-footer {
  margin-top: 44px;
  padding-top: 20px;
  border-top: 1px solid var(--border);
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: center;
  gap: 14px;
  font-size: 13px;
}
.pager { display: flex; gap: 14px; flex-wrap: wrap; }

footer {
  border-top: 1px solid var(--border);
  padding: 24px;
  color: var(--ink-dim);
  font-size: 13px;
}
.footer-inner {
  max-width: 1240px;
  margin: 0 auto;
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: center;
  gap: 14px;
}
.footer-links { display: flex; flex-wrap: wrap; gap: 18px; font-family: var(--font-mono); font-size: 12px; }
.footer-links a { color: var(--ink-dim); }
.footer-links a:hover { color: var(--green-300); }

@media (max-width: 860px) {
  .docs-layout { grid-template-columns: 1fr; gap: 0; }
  .sidebar { border-right: 0; border-bottom: 1px solid var(--border); padding: 18px 0; }
  .dl-grid { grid-template-columns: 1fr; }
}
"""


def slugify_heading(text: str) -> str:
    plain = re.sub(r"`([^`]+)`", r"\1", text)
    plain = re.sub(r"[^A-Za-z0-9\s-]", "", plain).strip().lower()
    return re.sub(r"[\s-]+", "-", plain)


def rewrite_href(href: str, root: str) -> str:
    if href.startswith(("http://", "https://", "mailto:", "#")):
        return href
    if href.startswith("../images/"):
        return root + href[3:]
    if href == "../CHANGELOG.md":
        return root + "docs/release-notes/"
    if href == "../README.md#building":
        return root + "docs/building-from-source/"
    if href.startswith("../"):
        return BLOB_BASE + href[3:]
    m = re.match(r"^([A-Za-z0-9_-]+\.md)(#.*)?$", href)
    if m:
        fname, anchor = m.group(1), m.group(2) or ""
        if fname in FILE_TO_SLUG:
            slug = FILE_TO_SLUG[fname]
            target = f"{root}docs/" if slug == "" else f"{root}docs/{slug}/"
            return target + anchor
    return href


def render_inline(text: str, root: str) -> str:
    tokens: list[str] = []

    def stash(html_str: str) -> str:
        idx = len(tokens)
        tokens.append(html_str)
        return f"\x00TOK{idx}\x00"

    # Inline code first so markdown syntax inside code is untouched
    text = re.sub(
        r"`([^`]+)`",
        lambda m: stash(f"<code>{html.escape(m.group(1))}</code>"),
        text,
    )
    # Images
    text = re.sub(
        r"!\[([^\]]*)\]\(([^)]+)\)",
        lambda m: stash(
            f'<img src="{html.escape(rewrite_href(m.group(2), root), quote=True)}" '
            f'alt="{html.escape(m.group(1), quote=True)}" />'
        ),
        text,
    )
    # Links
    def repl_link(m: re.Match[str]) -> str:
        label = render_inline_formatting(m.group(1))
        url = rewrite_href(m.group(2), root)
        return stash(f'<a href="{html.escape(url, quote=True)}">{label}</a>')

    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", repl_link, text)
    text = render_inline_formatting(text)
    for idx, tok in enumerate(tokens):
        text = text.replace(f"\x00TOK{idx}\x00", tok)
    return text


def render_inline_formatting(text: str) -> str:
    escaped = html.escape(text)
    escaped = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", escaped)
    escaped = re.sub(r"(?<!\*)\*([^*]+)\*(?!\*)", r"<em>\1</em>", escaped)
    return escaped


def is_table_sep(line: str) -> bool:
    s = line.strip()
    if not (s.startswith("|") and s.endswith("|")):
        return False
    cells = [c.strip() for c in s.strip("|").split("|")]
    return all(bool(re.match(r"^:?-{3,}:?$", c)) for c in cells)


def split_table_row(line: str) -> list[str]:
    return [c.strip() for c in line.strip().strip("|").split("|")]


def markdown_to_html(md: str, root: str) -> tuple[str, bool]:
    lines = md.splitlines()
    out: list[str] = []
    i = 0
    has_mermaid = False

    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        if not stripped:
            i += 1
            continue

        # Skip raw centered HTML hero blocks in docs/README.md since the site renders its own header
        if stripped.startswith(("<p align=", "<h1 align=")):
            block: list[str] = [line]
            i += 1
            if stripped.startswith("<p align=") and "</p>" not in stripped:
                while i < len(lines) and "</p>" not in lines[i]:
                    block.append(lines[i])
                    i += 1
                if i < len(lines):
                    block.append(lines[i])
                    i += 1
            continue

        # Fenced code blocks
        if stripped.startswith("```"):
            lang = stripped[3:].strip().lower()
            code_lines: list[str] = []
            i += 1
            while i < len(lines) and not lines[i].strip().startswith("```"):
                code_lines.append(lines[i])
                i += 1
            if i < len(lines):
                i += 1
            code_text = "\n".join(code_lines)
            if lang == "mermaid":
                has_mermaid = True
                out.append(f'<pre class="mermaid">{html.escape(code_text)}</pre>')
            else:
                cls = f' class="language-{html.escape(lang)}"' if lang else ""
                out.append(f"<pre><code{cls}>{html.escape(code_text)}</code></pre>")
            continue

        # Horizontal rule
        if stripped == "---":
            out.append("<hr />")
            i += 1
            continue

        # Headings
        hm = re.match(r"^(#{1,4})\s+(.+)$", stripped)
        if hm:
            level = len(hm.group(1))
            raw_title = hm.group(2).strip()
            hid = slugify_heading(raw_title)
            out.append(f'<h{level} id="{hid}">{render_inline(raw_title, root)}</h{level}>')
            i += 1
            continue

        # Callouts / blockquotes
        if stripped.startswith(">"):
            q_lines: list[str] = []
            while i < len(lines) and lines[i].strip().startswith(">"):
                q_lines.append(re.sub(r"^>\s?", "", lines[i].strip()))
                i += 1
            kind = "note"
            title = "Note"
            if q_lines:
                cm = re.match(r"^\[!(NOTE|TIP|WARNING|IMPORTANT)\]$", q_lines[0], re.IGNORECASE)
                if cm:
                    kind = cm.group(1).lower()
                    title = kind.capitalize()
                    q_lines = q_lines[1:]
            cls = "callout callout-warning" if kind == "warning" else "callout"
            body_html = " ".join(render_inline(l, root) for l in q_lines if l)
            out.append(
                f'<div class="{cls}"><div class="callout-title">{title}</div><p>{body_html}</p></div>'
            )
            continue

        # Tables
        if stripped.startswith("|") and i + 1 < len(lines) and is_table_sep(lines[i + 1]):
            headers = split_table_row(lines[i])
            i += 2
            rows: list[list[str]] = []
            while i < len(lines) and lines[i].strip().startswith("|"):
                rows.append(split_table_row(lines[i]))
                i += 1
            thead = "".join(f"<th>{render_inline(h, root)}</th>" for h in headers)
            tbody_rows = []
            for r in rows:
                tds = "".join(f"<td>{render_inline(c, root)}</td>" for c in r)
                tbody_rows.append(f"<tr>{tds}</tr>")
            out.append(
                f'<div class="table-wrap"><table><thead><tr>{thead}</tr></thead>'
                f'<tbody>{"".join(tbody_rows)}</tbody></table></div>'
            )
            continue

        # Unordered lists
        if stripped.startswith(("- ", "* ")):
            items: list[str] = []
            while i < len(lines) and lines[i].strip().startswith(("- ", "* ")):
                items.append(f"<li>{render_inline(lines[i].strip()[2:].strip(), root)}</li>")
                i += 1
            out.append(f"<ul>{''.join(items)}</ul>")
            continue

        # Ordered lists
        if re.match(r"^\d+\.\s+", stripped):
            items = []
            while i < len(lines) and re.match(r"^\d+\.\s+", lines[i].strip()):
                item_txt = re.sub(r"^\d+\.\s+", "", lines[i].strip())
                items.append(f"<li>{render_inline(item_txt, root)}</li>")
                i += 1
            out.append(f"<ol>{''.join(items)}</ol>")
            continue

        # Paragraph
        p_lines: list[str] = []
        while i < len(lines):
            cur = lines[i].strip()
            if (
                not cur
                or cur.startswith(("#", "```", ">", "|", "- ", "* ", "<p align=", "<h1 align="))
                or cur == "---"
                or re.match(r"^\d+\.\s+", cur)
            ):
                break
            p_lines.append(cur)
            i += 1
        out.append(f"<p>{render_inline(' '.join(p_lines), root)}</p>")

    return "\n".join(out), has_mermaid


def page_shell(
    title: str,
    description: str,
    root: str,
    active_nav: str,
    body_html: str,
    include_mermaid: bool = False,
) -> str:
    mermaid_script = ""
    if include_mermaid:
        mermaid_script = (
            '<script type="module">'
            'import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";'
            'mermaid.initialize({ startOnLoad: true, theme: "dark" });'
            '</script>'
        )

    dl_cls = ' class="active"' if active_nav == "download" else ""
    docs_cls = ' class="active"' if active_nav == "docs" else ""

    return f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>{html.escape(title)}</title>
  <meta name="description" content="{html.escape(description, quote=True)}" />
  <link rel="icon" type="image/png" href="{root}images/windows/anitty-icon.png" />
  <link rel="preconnect" href="https://fonts.googleapis.com" />
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600&family=JetBrains+Mono:wght@400;500;600&display=swap" rel="stylesheet" />
  <link rel="stylesheet" href="{root}assets/site.css" />
</head>
<body>
  <header class="topbar">
    <div class="topbar-inner">
      <a class="brand" href="{root}">
        <img src="{root}images/windows/anitty-icon.png" alt="" />
        <span>Anitty</span>
      </a>
      <nav class="topnav" aria-label="Primary">
        <a href="{root}download/"{dl_cls}>Download</a>
        <a href="{root}docs/"{docs_cls}>Docs</a>
        <a href="{REPO_URL}/releases">Releases</a>
        <a href="{REPO_URL}">GitHub</a>
      </nav>
    </div>
  </header>
{body_html}
  <footer>
    <div class="footer-inner">
      <span>Anitty &middot; Unofficial Win32 fork of <a href="https://github.com/ghostty-org/ghostty">Ghostty</a></span>
      <div class="footer-links">
        <a href="{root}download/">Download</a>
        <a href="{root}docs/">Docs</a>
        <a href="{root}docs/release-notes/">Release Notes</a>
        <a href="{REPO_URL}/wiki">Wiki</a>
        <a href="{REPO_URL}/blob/windows/CONTRIBUTING.md">Contributing</a>
        <a href="{REPO_URL}">GitHub</a>
      </div>
    </div>
  </footer>
  <script>
    for (const pre of document.querySelectorAll('pre:not(.mermaid)')) {{
      const code = pre.querySelector('code');
      if (!code) continue;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'copy-btn';
      btn.textContent = 'Copy';
      btn.addEventListener('click', async () => {{
        try {{
          await navigator.clipboard.writeText(code.innerText);
          btn.textContent = 'Copied';
          setTimeout(() => {{ btn.textContent = 'Copy'; }}, 1600);
        }} catch (_) {{
          btn.textContent = 'Failed';
          setTimeout(() => {{ btn.textContent = 'Copy'; }}, 1600);
        }}
      }});
      pre.appendChild(btn);
    }}
  </script>
  {mermaid_script}
</body>
</html>
"""


def latest_release_from_changelog(changelog_path: pathlib.Path) -> tuple[str, str]:
    text = changelog_path.read_text(encoding="utf-8")
    m = re.search(r"^##\s+\[(\d+\.\d+\.\d+)\]\s*-\s*(\d{4}-\d{2}-\d{2})", text, re.MULTILINE)
    if m:
        return m.group(1), m.group(2)
    return "1.4.1", "2026-12-22"


def build_download_page(version: str, rel_date: str) -> str:
    tag = f"v{version}"
    dl_base = f"{REPO_URL}/releases/download/{tag}"
    body = rf"""  <main class="dl-wrap">
    <section class="dl-hero">
      <img src="../images/windows/anitty-icon.png" alt="Anitty" />
      <h1>Download Anitty</h1>
      <div class="dl-version">Version {html.escape(version)} ({html.escape(rel_date)}) &middot; <a href="../docs/release-notes/">Release Notes</a> &middot; <a href="{dl_base}/SHA256SUMS.txt">SHA256SUMS.txt</a></div>
    </section>

    <div class="dl-grid">
      <div class="card">
        <h2>Windows Installer (Recommended)</h2>
        <p>Per-user Inno Setup installer into <code>%LOCALAPPDATA%\Programs\Anitty</code> with no admin rights required. Adds a Start menu shortcut and Explorer context menu entry.</p>
        <div class="btn-row">
          <a class="btn btn-primary" href="{dl_base}/Anitty-Windows-Setup-x64-avx2.exe">Installer x64 (AVX2)</a>
          <a class="btn" href="{dl_base}/Anitty-Windows-Setup-x64.exe">Installer x64 (Baseline)</a>
        </div>
        <p>Use <strong>AVX2</strong> for 2013+ CPUs (Intel Haswell / AMD Excavator or newer) or <strong>Baseline</strong> for older x64 machines.</p>
      </div>

      <div class="card">
        <h2>Portable Zip</h2>
        <p>Extract anywhere and run <code>anitty\bin\anitty.exe</code>. Bundles ConPTY (<code>conpty.dll</code> + <code>OpenConsole.exe</code>), Mesa3D VM fallback (<code>bin\mesa\</code>), themes, and shell integration.</p>
        <div class="btn-row">
          <a class="btn btn-primary" href="{dl_base}/Anitty-Windows-x64-avx2.zip">Portable Zip x64 (AVX2)</a>
          <a class="btn" href="{dl_base}/Anitty-Windows-x64.zip">Portable Zip x64 (Baseline)</a>
        </div>
        <p>Keep the <code>bin\</code> and <code>share\</code> directory layout intact when extracting.</p>
      </div>
    </div>

    <div class="dl-grid">
      <div class="card">
        <h3>Silent Install &amp; In-App Updates</h3>
        <pre><code>Anitty-Windows-Setup-x64-avx2.exe /VERYSILENT /CURRENTUSER /TASKS="contextmenu"
"%LOCALAPPDATA%\Programs\Anitty\unins000.exe" /VERYSILENT</code></pre>
        <p>After installing, open the Command Palette (<code>ctrl+shift+p</code>) and run <strong>Check for Updates</strong> to verify checksums and upgrade in place.</p>
      </div>

      <div class="card">
        <h3>Requirements &amp; Source</h3>
        <table>
          <tbody>
            <tr><td><strong>OS</strong></td><td>Windows 11 or Windows 10 (1809+) x64</td></tr>
            <tr><td><strong>Graphics</strong></td><td>OpenGL 4.3 GPU driver, or automatic bundled Mesa3D fallback on VMs / RDP</td></tr>
            <tr><td><strong>Nightly</strong></td><td><a href="{REPO_URL}/releases/tag/nightly">Rolling Nightly Pre-release</a> (latest <code>windows</code> branch builds)</td></tr>
            <tr><td><strong>Source</strong></td><td><a href="../docs/building-from-source/">Build from Source with Zig</a> &middot; <a href="{REPO_URL}/releases">All GitHub Releases</a></td></tr>
          </tbody>
        </table>
      </div>
    </div>
  </main>"""
    return page_shell(
        title="Download Anitty",
        description="Download Anitty for Windows x64 (AVX2 and baseline installers and portable zips).",
        root="../",
        active_nav="download",
        body_html=body,
    )


def render_sidebar(current_slug: str, root: str) -> str:
    groups_html: list[str] = []
    for group_title, items in NAV_GROUPS:
        lis: list[str] = []
        for label, slug, _ in items:
            href = f"{root}docs/" if slug == "" else f"{root}docs/{slug}/"
            cls = ' class="active"' if slug == current_slug else ""
            lis.append(f'<li><a href="{href}"{cls}>{html.escape(label)}</a></li>')
        groups_html.append(
            f'<div class="sidebar-group"><div class="sidebar-heading">{html.escape(group_title)}</div>'
            f'<ul>{"".join(lis)}</ul></div>'
        )
    return f'<aside class="sidebar" aria-label="Documentation navigation">{"".join(groups_html)}</aside>'


def build_doc_page(
    title: str,
    slug: str,
    source_rel: str,
    md_text: str,
    root: str,
) -> str:
    content_html, has_mermaid = markdown_to_html(md_text, root)
    if slug == "" and not content_html.lstrip().startswith("<h1"):
        content_html = "<h1>Anitty Documentation</h1>\n" + content_html

    idx = next((i for i, (_, s, _) in enumerate(FLAT_NAV) if s == slug), -1)
    pager_parts: list[str] = []
    if idx > 0:
        prev_label, prev_slug, _ = FLAT_NAV[idx - 1]
        prev_href = f"{root}docs/" if prev_slug == "" else f"{root}docs/{prev_slug}/"
        pager_parts.append(f'<a href="{prev_href}">&larr; {html.escape(prev_label)}</a>')
    if 0 <= idx < len(FLAT_NAV) - 1:
        next_label, next_slug, _ = FLAT_NAV[idx + 1]
        next_href = f"{root}docs/{next_slug}/"
        pager_parts.append(f'<a href="{next_href}">{html.escape(next_label)} &rarr;</a>')

    edit_url = f"{REPO_URL}/edit/windows/{source_rel}"
    body = f"""  <div class="docs-layout">
    {render_sidebar(slug, root)}
    <article class="doc-main">
      {content_html}
      <div class="doc-footer">
        <a href="{edit_url}">Edit this page on GitHub</a>
        <div class="pager">{' '.join(pager_parts)}</div>
      </div>
    </article>
  </div>"""
    return page_shell(
        title=f"{title} | Anitty Docs",
        description=f"Anitty Windows documentation: {title}.",
        root=root,
        active_nav="docs",
        body_html=body,
        include_mermaid=has_mermaid,
    )


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=pathlib.Path, default=pathlib.Path("_site"))
    args = parser.parse_args(argv)

    repo_root = pathlib.Path(__file__).resolve().parent.parent
    out_dir: pathlib.Path = args.out
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    # Static assets and landing page
    shutil.copy2(repo_root / "site" / "index.html", out_dir / "index.html")
    (out_dir / ".nojekyll").write_text("", encoding="utf-8")

    assets_dir = out_dir / "assets"
    assets_dir.mkdir(parents=True, exist_ok=True)
    (assets_dir / "site.css").write_text(SHARED_CSS, encoding="utf-8")

    img_out = out_dir / "images" / "windows"
    img_out.mkdir(parents=True, exist_ok=True)
    for png in sorted((repo_root / "images" / "windows").glob("anitty-*.png")):
        shutil.copy2(png, img_out / png.name)

    # Download page
    version, rel_date = latest_release_from_changelog(repo_root / "CHANGELOG.md")
    dl_dir = out_dir / "download"
    dl_dir.mkdir(parents=True, exist_ok=True)
    (dl_dir / "index.html").write_text(build_download_page(version, rel_date), encoding="utf-8")

    # Docs pages
    docs_root = repo_root / "docs"
    for label, slug, fname in FLAT_NAV:
        if slug == "release-notes":
            md_text = (repo_root / "CHANGELOG.md").read_text(encoding="utf-8")
            # Hide an empty [Unreleased] heading on the public Release Notes page
            md_text = re.sub(r"^##\s+\[?Unreleased\]?\s*\n+(?=##\s+)", "", md_text, flags=re.MULTILINE | re.IGNORECASE)
            source_rel = "CHANGELOG.md"
        else:
            assert fname is not None
            md_text = (docs_root / fname).read_text(encoding="utf-8")
            source_rel = f"docs/{fname}"

        if slug == "":
            dest = out_dir / "docs" / "index.html"
            root = "../"
        else:
            dest = out_dir / "docs" / slug / "index.html"
            root = "../../"
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(
            build_doc_page(label, slug, source_rel, md_text, root),
            encoding="utf-8",
        )

    print(f"Built Anitty site into {out_dir} (version {version}, {len(FLAT_NAV)} doc pages + landing + download).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
