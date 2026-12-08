#!/usr/bin/env python3
"""Small static sanity checker for the Dhaka 2099 GDScript sources.

It does not replace opening the project in Godot, but it catches the usual
typos: unbalanced brackets, spaces used for indentation, duplicate functions,
and calls to helper methods that do not exist.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "scripts")


def strip_code(line: str) -> str:
    out = []
    i = 0
    in_str = None
    while i < len(line):
        ch = line[i]
        if in_str:
            if ch == "\\":
                i += 2
                continue
            if ch == in_str:
                in_str = None
            i += 1
            continue
        if ch == "#":
            break
        if ch in "\"'":
            in_str = ch
            i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def check_file(path: str) -> list:
    problems = []
    name = os.path.basename(path)
    text = open(path, encoding="utf-8").read()
    depth = 0
    funcs = {}
    class_name = None
    for lineno, raw in enumerate(text.splitlines(), 1):
        if not raw.strip():
            continue
        if raw.startswith(" ") and not raw.startswith("\t"):
            problems.append(f"{name}:{lineno}: indented with spaces")
        if re.match(r"^class_name (\w+)", raw):
            class_name = raw.split()[1]
        m = re.match(r"^func (\w+)\(", raw)
        if m:
            fn = m.group(1)
            if fn in funcs:
                problems.append(f"{name}:{lineno}: duplicate func {fn} (first at {funcs[fn]})")
            funcs[fn] = lineno
        code = strip_code(raw)
        for ch in code:
            if ch in "([{":
                depth += 1
            elif ch in ")]}":
                depth -= 1
                if depth < 0:
                    problems.append(f"{name}:{lineno}: closing bracket without opener")
                    depth = 0
    if depth != 0:
        problems.append(f"{name}: unbalanced brackets, depth={depth}")
    return problems, class_name, funcs


def main() -> int:
    all_problems = []
    classes = {}
    methods = {}
    for f in sorted(os.listdir(SCRIPTS)):
        if not f.endswith(".gd"):
            continue
        p = os.path.join(SCRIPTS, f)
        probs, cname, funcs = check_file(p)
        all_problems.extend(probs)
        if cname:
            if cname in classes:
                all_problems.append(f"duplicate class_name {cname} in {f} and {classes[cname]}")
            classes[cname] = f
            methods[cname] = set(funcs)

    # cross-check calls on autoload / known typed members
    known = {
        "Globals": {"t", "toggle_lang", "format_time", "save_settings", "load_settings",
                    "apply_volume"},
        "Audio": {"play_3d", "play_ui", "start_ambient", "stop_ambient"},
    }
    known.update({k: v for k, v in methods.items()})
    alias = {
        "_hud": "Hud", "player": "Player", "_player": "Player",
        "_boss": "Boss", "_visual": "CharVisual", "radar": "Radar",
        "crosshair": "Crosshair",
    }
    known = {**known, **{a: methods.get(c, set()) for a, c in alias.items()}}
    known["_boss"] = methods.get("Boss", set()) | methods.get("Terrorist", set())
    builtin = {
        "add_child", "remove_child", "queue_free", "queue_redraw", "get_tree",
        "get_node", "get_node_or_null", "find_child", "connect", "emit",
        "set_physics_process", "set_process", "set_process_input", "is_inside_tree",
        "get_global_rect", "get_global_mouse_position", "accept_event", "get_class",
    }
    for v in list(known):
        known[v] = known[v] | builtin
    call_re = re.compile(r"\b(_hud|player|_player|_boss|_visual|radar|crosshair|Globals|Audio)\.(\w+)\(")
    for f in sorted(os.listdir(SCRIPTS)):
        if not f.endswith(".gd"):
            continue
        text = open(os.path.join(SCRIPTS, f), encoding="utf-8").read()
        for lineno, raw in enumerate(text.splitlines(), 1):
            for var, method in call_re.findall(strip_code(raw)):
                pool = None
                if var in known:
                    pool = known[var]
                if pool is not None and method not in pool:
                    all_problems.append(f"{f}:{lineno}: {var}.{method}() not found")

    if all_problems:
        print("\n".join(all_problems))
        print(f"\n{len(all_problems)} problem(s)")
        return 1
    print(f"OK - {len(classes)} classes, no structural problems found")
    return 0


if __name__ == "__main__":
    sys.exit(main())
