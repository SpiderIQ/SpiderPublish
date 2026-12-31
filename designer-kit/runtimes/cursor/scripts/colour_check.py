#!/usr/bin/env python3
"""The shelf's colour rule, run on a component folder before you hand it in.

A shelf (marketplace) component is styled by whatever site installs it, so its
CSS may only colour through the theme variables every site emits. The shelf
refuses a component that breaks this with a 422. This file is a line-for-line
copy of the shelf's own check, so it gives the same answer before you push:

  * a fixed colour (#hex, rgb()/hsl()/oklch()…, a colour name) outside a
    var() fallback  -> "bare_colour"
  * a var(--name) that no site emits and the part does not declare itself
    -> "phantom_token" (its fallback would render on every site, forever)

Shadows and filters (box-shadow, text-shadow, filter, backdrop-filter) may keep
fixed colours: that is depth, not palette. transparent, currentColor and
inherit are always fine.

Usage:
  python3 colour_check.py <components/slug>        # the folder's style.css (what the shelf checks)
                                                    # and each layouts/<id>/style.css
  python3 colour_check.py --css <file.css>          # one CSS file
  python3 colour_check.py --json …                  # machine-readable answer

Exit 0 = clean, 1 = violations, 2 = cannot check (no CSS found, unreadable).

Keep in lockstep with the shelf: test_colour_check.py, in the same scripts/
folder as this file, runs this copy and the shelf's module on the same inputs
when SHELF_CONTRACT points at it.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

# ---------------------------------------------------------------------------
# The vocabulary (copied from the shelf; change only together with it)
# ---------------------------------------------------------------------------

#: Injected into every component's ``:host`` by the renderer.
HOST_TOKENS: frozenset[str] = frozenset(
    {
        # Palette — canonical names.
        "primary",
        "primary-fg",
        "surface",
        "surface-elevated",
        "subtle",
        "body-text",
        "heading",
        # Aliases the shipped library was authored against.
        "bg",
        "bg-elevated",
        "text",
        "border-subtle",
        # Scrim over media, and the fixed-light foreground that sits on it.
        "overlay",
        "overlay-fg",
        # Status — fixed, not tenant-configurable.
        "success",
        "success-fg",
        "warning",
        "warning-fg",
        "danger",
        "danger-fg",
        # Typography.
        "font-body",
        "font-heading",
        "font-mono",
    }
)

#: Names a component may NOT use, with the token the shelf suggests instead.
RETIRED_TOKENS: dict[str, str] = {
    "secondary": "surface-elevated",
    "accent": "primary",
    "muted": "subtle",
    "text-muted": "body-text",
    "fg-muted": "body-text",
    "fg-subtle": "subtle",
    "border": "border-subtle",
    "line": "border-subtle",
    "bg-muted": "surface-elevated",
    "gold": "primary",
    "white": "heading",
    "warn": "warning",
    "error": "danger",
    "accent-danger": "danger",
    "accent-warning": "warning",
    "accent-warning-fg": "warning-fg",
    "secondary-fg": "body-text",
    "accent-fg": "primary-fg",
}

#: Declared on ``:root`` by the default theme. These inherit into the shadow tree.
ROOT_TOKENS: frozenset[str] = frozenset(
    {
        "primary",
        "primary-rgb",
        "surface",
        "surface-elevated",
        "subtle",
        "body-text",
        "heading",
        "font-body",
        "font-heading",
        "font-mono",
    }
)

#: Every token a component may reference.
EMITTED_TOKENS: frozenset[str] = HOST_TOKENS | ROOT_TOKENS

# ---------------------------------------------------------------------------
# Colour detection
# ---------------------------------------------------------------------------

_HEX = re.compile(r"#[0-9a-fA-F]{3,8}\b")
_FUNC = re.compile(r"\b(?:rgba?|hsla?|hwb|lab|lch|oklab|oklch|color)\s*\(", re.I)

#: Named CSS colours that carry a real hue. transparent, currentColor and
#: inherit are deliberately absent.
_NAMED = re.compile(
    r"(?<![\w-])(?:"
    r"black|white|red|green|blue|yellow|orange|purple|pink|brown|gray|grey"
    r"|cyan|magenta|lime|navy|teal|olive|maroon|silver|gold|beige|ivory"
    r"|crimson|indigo|violet|salmon|khaki|plum|orchid|tan|coral|azure"
    r")(?![\w-])",
    re.I,
)

#: Properties whose values may carry a bare colour without harming theming.
_NEUTRAL_PROPERTIES = frozenset(
    {
        "box-shadow",
        "text-shadow",
        "filter",
        "backdrop-filter",
        "-webkit-box-shadow",
        "-webkit-filter",
        "-webkit-backdrop-filter",
    }
)


@dataclass
class Violation:
    """One place a component escapes the theme."""

    kind: str  # "bare_colour" | "phantom_token"
    detail: str
    context: str

    def __str__(self) -> str:  # pragma: no cover - display only
        return f"{self.kind}: {self.detail}  in  {self.context}"


@dataclass
class ContractReport:
    slug: str
    violations: list[Violation] = field(default_factory=list)
    tokens_used: set[str] = field(default_factory=set)

    @property
    def ok(self) -> bool:
        return not self.violations

    @property
    def bare_colours(self) -> list[Violation]:
        return [v for v in self.violations if v.kind == "bare_colour"]

    @property
    def phantom_tokens(self) -> list[Violation]:
        return [v for v in self.violations if v.kind == "phantom_token"]


def _strip_comments(css: str) -> str:
    return re.sub(r"/\*.*?\*/", " ", css, flags=re.S)


def _split_var(inner: str) -> tuple[str, str]:
    """Split a ``var(...)`` body into (token-name, fallback)."""
    depth = 0
    for i, ch in enumerate(inner):
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        elif ch == "," and depth == 0:
            return inner[:i].strip(), inner[i + 1 :].strip()
    return inner.strip(), ""


def extract_var_calls(css: str) -> list[tuple[str, str]]:
    """Return every ``var()`` in ``css`` as ``(token-name, fallback-text)``."""
    out: list[tuple[str, str]] = []
    idx = 0
    while True:
        m = re.compile(r"\bvar\s*\(").search(css, idx)
        if not m:
            return out
        depth = 1
        j = m.end()
        while j < len(css) and depth:
            if css[j] == "(":
                depth += 1
            elif css[j] == ")":
                depth -= 1
            j += 1
        if depth:  # unbalanced — treat the rest as the body
            j = len(css)
        name, fallback = _split_var(css[m.end() : j - 1])
        out.append((name, fallback))
        if fallback:
            out.extend(extract_var_calls(fallback))
        idx = j


def _blank_var_calls(css: str) -> str:
    """Replace every ``var(...)`` with spaces, preserving offsets.

    Colour literals inside a var() are fallbacks, which is exactly what the
    rule asks for. Only what survives this pass is a bare colour.
    """
    out = list(css)
    idx = 0
    while True:
        m = re.compile(r"\bvar\s*\(").search(css, idx)
        if not m:
            return "".join(out)
        depth = 1
        j = m.end()
        while j < len(css) and depth:
            if css[j] == "(":
                depth += 1
            elif css[j] == ")":
                depth -= 1
            j += 1
        if depth:
            j = len(css)
        for k in range(m.start(), j):
            out[k] = " "
        idx = j


_DECL = re.compile(r"([-a-zA-Z]+)\s*:\s*([^;{}]*)")


_LOCAL_DECL = re.compile(r"(?:^|[;{\s])--([a-zA-Z][\w-]*)\s*:")


def declared_tokens(css: str) -> set[str]:
    """Custom properties the component declares itself (``--dir-accent: …``)."""
    return set(_LOCAL_DECL.findall(_strip_comments(css or "")))


def check_css(css: str, slug: str = "<inline>") -> ContractReport:
    """Assess one component's CSS against the shelf's colour rule."""
    report = ContractReport(slug=slug)
    if not css:
        return report

    body = _strip_comments(css)
    own = declared_tokens(body) - EMITTED_TOKENS

    for name, _fallback in extract_var_calls(body):
        if not name.startswith("--"):
            continue
        token = name[2:]
        report.tokens_used.add(token)
        if token not in EMITTED_TOKENS and token not in own:
            swap = RETIRED_TOKENS.get(token)
            report.violations.append(
                Violation(
                    kind="phantom_token",
                    detail=name,
                    context=(
                        f"nothing emits this token — use var(--{swap}) instead"
                        if swap
                        else "nothing emits this token, so the fallback renders "
                        "on every tenant; use a token from EMITTED_TOKENS"
                    ),
                )
            )

    stripped = _blank_var_calls(body)
    for prop, value in _DECL.findall(stripped):
        if prop.lower() in _NEUTRAL_PROPERTIES:
            continue
        for pattern in (_HEX, _FUNC, _NAMED):
            hit = pattern.search(value)
            if hit:
                report.violations.append(
                    Violation(
                        kind="bare_colour",
                        detail=hit.group(0).strip("("),
                        context=f"{prop}: {value.strip()[:70]}",
                    )
                )
                break

    return report


# ---------------------------------------------------------------------------
# The folder runner (kit only: the shelf reads the css field, the folder holds
# it as style.css)
# ---------------------------------------------------------------------------


def _targets(folder: Path) -> list[tuple[str, Path, bool]]:
    """(label, file, gated_by_shelf) for every CSS file of a component folder."""
    out: list[tuple[str, Path, bool]] = []
    main = folder / "style.css"
    if main.is_file():
        out.append(("style.css", main, True))
    layouts = folder / "layouts"
    if layouts.is_dir():
        for css in sorted(layouts.glob("*/style.css")):
            out.append((str(css.relative_to(folder)), css, False))
    return out


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description="The shelf's colour rule, on a component folder.")
    p.add_argument("folder", nargs="?", help="components/<slug> folder")
    p.add_argument("--css", help="check one CSS file instead of a folder")
    p.add_argument("--json", action="store_true", help="print the answer as JSON")
    a = p.parse_args(argv)

    if a.css:
        f = Path(a.css)
        if not f.is_file():
            print(f"CANNOT {f}: no such file", file=sys.stderr)
            return 2
        slug = f.stem
        targets = [(f.name, f, True)]
    elif a.folder:
        folder = Path(a.folder)
        if not folder.is_dir():
            print(f"CANNOT {folder}: not a folder", file=sys.stderr)
            return 2
        slug = folder.name
        targets = _targets(folder)
        if not targets:
            print(f"CANNOT {folder}: no style.css (and no layouts/<id>/style.css)", file=sys.stderr)
            return 2
    else:
        p.error("give a components/<slug> folder or --css <file>")
        return 2

    results = []
    total = 0
    for label, f, gated in targets:
        try:
            css = f.read_text(encoding="utf-8")
        except OSError as e:
            print(f"CANNOT {f}: {e}", file=sys.stderr)
            return 2
        r = check_css(css, slug)
        total += len(r.violations)
        results.append(
            {
                "file": label,
                "shelf_checks_this": gated,
                "ok": r.ok,
                "violations": [{"kind": v.kind, "found": v.detail, "where": v.context} for v in r.violations],
                "tokens_used": sorted(r.tokens_used),
            }
        )

    if a.json:
        print(json.dumps({"slug": slug, "ok": total == 0, "files": results}, indent=2))
    else:
        for res in results:
            note = "" if res["shelf_checks_this"] else "  (layout CSS: the shelf does not gate it yet; a palette cannot reach a fixed colour here either)"
            if res["ok"]:
                print(f"PASS colour {res['file']}: 0 fixed colours, 0 invented names{note}")
            else:
                print(f"FAIL colour {res['file']}: {len(res['violations'])} problem(s){note}")
                for v in res["violations"]:
                    print(f"     {v['kind']}: {v['found']}  —  {v['where']}")
        if total:
            print("     Fix: replace each colour with var(--<token>, <the colour you had>). Allowed tokens:")
            print("     " + ", ".join("--" + t for t in sorted(EMITTED_TOKENS)))
    return 0 if total == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
