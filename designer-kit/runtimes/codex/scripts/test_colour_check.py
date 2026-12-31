#!/usr/bin/env python3
"""The kit's colour check must give the shelf's answer, never a weaker one.

Two layers:

1. Always: every case in colour_fixtures.json is run through colour_check.py and
   compared with the answer the shelf gave when the fixtures were frozen.
2. When SHELF_CONTRACT names the shelf's own module (component_token_contract.py
   in the SpiderIQ codebase), the same inputs AND every component CSS in this
   kit's shared/components/*.json are run through BOTH, and every answer must
   match exactly: same verdict, same violations in the same order, same tokens.

   SHELF_CONTRACT=/path/to/component_token_contract.py python3 test_colour_check.py
   python3 test_colour_check.py --freeze     # rewrite the fixtures from the shelf (needs SHELF_CONTRACT)

Exit 0 = every case matches; 1 = a mismatch; 2 = cannot run.
"""

from __future__ import annotations

import importlib.util
import json
import os
import sys
from pathlib import Path

sys.dont_write_bytecode = True  # never leave __pycache__ in the kit (runtimes/ is compared byte for byte)

HERE = Path(__file__).resolve().parent
FIXTURES = HERE / "colour_fixtures.json"

# The inputs. Each one pins a branch of the rule; keep adding, never remove.
CASES: dict[str, str] = {
    "clean_tokens": ":host{display:block;background:var(--surface,#fff);color:var(--body-text,#333)}",
    "bare_hex": ".a{color:#ff0000}",
    "bare_short_hex": ".a{border:1px solid #abc}",
    "bare_rgb": ".a{background:rgb(10,20,30)}",
    "bare_rgba_spaces": ".a{background: rgba ( 0 0 0 / 50% )}",
    "bare_hsl": ".a{color:hsl(200 50% 50%)}",
    "bare_oklch": ".a{color:oklch(0.7 0.1 200)}",
    "bare_color_fn": ".a{color:color(display-p3 1 0 0)}",
    "bare_named": ".a{color:white}",
    "named_in_word_ok": ".a{font-family:'Goldman',sans-serif;grid-area:redbox}",
    "transparent_currentcolor_inherit": ".a{background:transparent;border-color:currentColor;color:inherit}",
    "fallback_ok": ".a{color:var(--primary,#1d4ed8)}",
    "nested_fallback_ok": ".a{color:var(--heading,var(--body-text,#111))}",
    "nested_phantom_inner": ".a{color:var(--heading,var(--accent,#111))}",
    "phantom_retired": ".a{color:var(--muted,#999)}",
    "phantom_retired_accent": ".a{background:var(--accent)}",
    "phantom_unknown": ".a{color:var(--brand-primary,#111)}",
    "own_declared_ok": ":host{--dir-accent:var(--primary,#06c)} .a{color:var(--dir-accent)}",
    "own_declared_bare_value": ":host{--dir-accent:#06c} .a{color:var(--dir-accent)}",
    "declared_emitted_name": ":host{--primary:#000} .a{color:var(--primary)}",
    "neutral_box_shadow_ok": ".a{box-shadow:0 1px 2px rgba(0,0,0,.2)}",
    "neutral_filter_ok": ".a{filter:drop-shadow(0 0 2px #000);backdrop-filter:blur(4px)}",
    "neutral_webkit_ok": ".a{-webkit-box-shadow:0 0 0 #000}",
    "comment_hidden": "/* color:#ff0000; var(--accent) */ .a{color:var(--heading)}",
    "unbalanced_var": ".a{color:var(--heading, #fff",
    "rgba_around_primary_rgb_flagged": ".a{background:rgba(var(--primary-rgb),0.1)}",
    "rgb_around_var_flagged": ".a{background:rgb(var(--primary-rgb))}",
    "status_tokens_ok": ".a{color:var(--danger-fg);background:var(--danger)}",
    "alias_tokens_ok": ".a{color:var(--text);background:var(--bg-elevated);border-color:var(--border-subtle)}",
    "gradient_bare": ".a{background:linear-gradient(90deg,#fff,var(--primary))}",
    "gradient_tokens_ok": ".a{background:linear-gradient(90deg,var(--surface),var(--primary))}",
    "several_in_one": ".a{color:#000;background:var(--secondary,#eee);border:1px solid red}",
    "media_query": "@media (max-width:600px){.a{color:#123456}}",
    "var_without_dashes": ".a{color:var(primary)}",
    "empty": "",
    "uppercase_named": ".a{color:BLACK}",
    "font_tokens_ok": ".a{font-family:var(--font-heading,serif)}",
    # one declaration per colour word the shelf knows: a word dropped from the kit's list shows here
    "every_named_colour": ".n0{color:black}.n1{color:white}.n2{color:red}.n3{color:green}.n4{color:blue}.n5{color:yellow}.n6{color:orange}.n7{color:purple}.n8{color:pink}.n9{color:brown}.n10{color:gray}.n11{color:grey}.n12{color:cyan}.n13{color:magenta}.n14{color:lime}.n15{color:navy}.n16{color:teal}.n17{color:olive}.n18{color:maroon}.n19{color:silver}.n20{color:gold}.n21{color:beige}.n22{color:ivory}.n23{color:crimson}.n24{color:indigo}.n25{color:violet}.n26{color:salmon}.n27{color:khaki}.n28{color:plum}.n29{color:orchid}.n30{color:tan}.n31{color:coral}.n32{color:azure}",
}


def _load(path: Path, name: str):
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise ImportError(f"cannot load {path}")
    mod = importlib.util.module_from_spec(spec)
    sys.modules[name] = mod  # dataclasses need the module registered
    spec.loader.exec_module(mod)
    return mod


def _answer(mod, css: str, slug: str) -> dict:
    r = mod.check_css(css, slug)
    return {
        "ok": r.ok,
        "violations": [[v.kind, v.detail, v.context] for v in r.violations],
        "tokens_used": sorted(r.tokens_used),
    }


def _kit_component_css() -> dict[str, str]:
    """Every css string in this kit's components/*.json (shared/components, or a runtime's components)."""
    out: dict[str, str] = {}
    roots = [p / "components" for p in (HERE.parent, HERE.parents[1]) if (p / "components").is_dir()]
    if not roots:
        return out
    root = roots[0]

    def walk(o, path: str, fname: str) -> None:
        if isinstance(o, dict):
            for k, v in o.items():
                if k == "css" and isinstance(v, str):
                    out[f"kit:{fname}{path}.css"] = v
                walk(v, f"{path}.{k}", fname)
        elif isinstance(o, list):
            for i, v in enumerate(o):
                walk(v, f"{path}[{i}]", fname)

    for f in sorted(root.glob("*.json")):
        try:
            walk(json.loads(f.read_text(encoding="utf-8")), "", f.name)
        except ValueError:
            continue
    return out


def main(argv: list[str]) -> int:
    kit = _load(HERE / "colour_check.py", "kit_colour_check")
    shelf_path = os.environ.get("SHELF_CONTRACT")
    shelf = _load(Path(shelf_path), "shelf_component_token_contract") if shelf_path else None

    if "--freeze" in argv:
        if shelf is None:
            print("CANNOT --freeze needs SHELF_CONTRACT (the shelf's own module)", file=sys.stderr)
            return 2
        frozen = {name: _answer(shelf, css, name) for name, css in CASES.items()}
        FIXTURES.write_text(json.dumps(frozen, indent=1, ensure_ascii=False, sort_keys=True) + "\n", encoding="utf-8")
        print(f"froze {len(frozen)} shelf answers into {FIXTURES.name}")
        return 0

    try:
        frozen = json.loads(FIXTURES.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        print(f"CANNOT read {FIXTURES.name}: {e}", file=sys.stderr)
        return 2

    failures: list[str] = []
    missing = sorted(set(CASES) - set(frozen))
    if missing:
        failures.append(f"cases with no frozen shelf answer: {', '.join(missing)} (run --freeze with SHELF_CONTRACT)")

    compared_frozen = 0
    for name, css in CASES.items():
        if name not in frozen:
            continue
        compared_frozen += 1
        got = _answer(kit, css, name)
        if got != frozen[name]:
            failures.append(f"{name}: kit {got} != frozen shelf {frozen[name]}")

    compared_live = 0
    if shelf is not None:
        inputs = dict(CASES)
        inputs.update(_kit_component_css())
        for name, css in inputs.items():
            compared_live += 1
            a, b = _answer(kit, css, name), _answer(shelf, css, name)
            if a != b:
                failures.append(f"{name}: kit {a} != shelf {b}")
        # The vocabularies themselves must be identical.
        for attr in ("HOST_TOKENS", "ROOT_TOKENS", "EMITTED_TOKENS", "RETIRED_TOKENS", "_NEUTRAL_PROPERTIES"):
            if getattr(kit, attr) != getattr(shelf, attr):
                failures.append(f"{attr} differs from the shelf's")
        for attr in ("_HEX", "_FUNC", "_NAMED", "_DECL", "_LOCAL_DECL"):
            ka, sa = getattr(kit, attr), getattr(shelf, attr)
            if (ka.pattern, ka.flags) != (sa.pattern, sa.flags):
                failures.append(f"regex {attr} differs from the shelf's")

    print(f"colour check parity: {compared_frozen} case(s) vs the frozen shelf answers"
          + (f", {compared_live} input(s) + the vocabulary vs the shelf's own module" if shelf else
             " (set SHELF_CONTRACT to also compare with the shelf's own module)"))
    if compared_frozen == 0:
        print("FAIL: compared nothing")
        return 1
    for f in failures:
        print(f"FAIL {f}")
    if failures:
        return 1
    print("PASS: the kit's colour check gives the shelf's answer on every input")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
