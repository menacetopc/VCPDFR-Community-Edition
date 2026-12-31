"""Writes docs/reference/ from the source code: every game function, event, saved value and module of VCPDFR.

    python tools/build-reference.py            writes the pages
    python tools/build-reference.py --check    fails when a page is out of date (used by GitHub)

Nothing is described twice: the text of a module or function is the comment that stands above it in the code.
"""
import collections
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/reference"
NOTE = "<!-- Written by tools/build-reference.py. Change the code, then run it again. -->\n"
LUAU = [ROOT / "scripts/vcpdfr.luau"] + sorted(p for p in (ROOT / "scripts/lib/vcpdfr").rglob("*.luau")
                                               if not re.match(r"lang_|languages|locale_glyphs|hud_atlas|voice_packs", p.name))
PLUGINS = sorted(p for p in (ROOT / "plugins-source").rglob("*") if p.suffix in (".rs", ".cpp", ".hpp") and "tests" not in p.parts)


def name(path):
    text = path.relative_to(ROOT).as_posix()
    return text.replace("scripts/lib/vcpdfr/", "").replace("scripts/", "").replace("plugins-source/", "").replace("src/", "")


def cell(text):
    return text.replace("|", "\\|").replace("\n", " ").strip()


def files(names, most=4):
    names = sorted(names)
    more = f" and {len(names) - most} more" if len(names) > most else ""
    return ", ".join(f"`{n}`" for n in names[:most]) + more


def natives():
    signatures, users = collections.defaultdict(set), collections.defaultdict(set)
    for path in LUAU:
        for native, signature in re.findall(r'"((?:[A-Z][A-Z0-9]+)::_?[A-Z0-9_]+)"\s*,\s*(?:"([^"]*->[^"]*)")?', path.read_text(encoding="utf-8")):
            users[native].add(name(path))
            if signature:
                signatures[native].add(signature)
    for path in PLUGINS:
        for native in re.findall(r"\b([A-Z][A-Z0-9]+::_?[A-Z][A-Z0-9_]+)\b", path.read_text(encoding="utf-8")):
            users[native].add(name(path))
    groups = collections.defaultdict(list)
    for native in sorted(users):
        groups[native.split("::")[0]].append(native)
    text = NOTE + f"# Game functions\n\n{len(users)} functions of the game and of VISE that VCPDFR calls. The signature is the one of `vise.native.call`: " \
        "`h` entity handle, `i32`/`u32`/`u64` whole numbers, `f32` decimal number, `b` yes or no, `v3` position, `buf` memory; after `->` what comes back.\n"
    for group, members in sorted(groups.items()):
        text += f"\n## {group}\n\n| Function | Signature | Used in |\n| --- | --- | --- |\n"
        for native in members:
            text += f"| `{native}` | {' or '.join(f'`{s}`' for s in sorted(signatures[native])) or 'in a plugin'} | {files(users[native])} |\n"
    return text


def events():
    sent, heard = collections.defaultdict(set), collections.defaultdict(set)
    for path in LUAU:
        source = path.read_text(encoding="utf-8")
        for event in re.findall(r'\bemit\(\s*"([\w.]+)"', source) + re.findall(r'\bask\(\s*"([\w.]+)"', source):
            sent[event].add(name(path))
        for event in re.findall(r'\bon\(\s*"([\w.]+)"', source):
            heard[event].add(name(path))
        # events sent through a small helper: "vcpdfr.core.locker." .. what
        for prefix in re.findall(r'"(vcpdfr\.[\w.]+\.)"\s*\.\.', source):
            for what in re.findall(r'\brs_send\(\s*"(\w+)"', source):
                sent[prefix + what].add(name(path))
    for path in PLUGINS:
        source = path.read_text(encoding="utf-8")
        for event in re.findall(r'(?:send\([^"]*|answer\(|Str::new\(|name = if \w+ \{ |else \{ )"(vcpdfr\.[\w.]+)"', source):
            sent[event].add(name(path))
        for event in re.findall(r'"(vcpdfr\.[\w.]+)"', source):
            if name(path) not in sent[event]:
                heard[event].add(name(path))
    every = sorted(e for e in set(sent) | set(heard) if e.startswith("vcpdfr.") and not e.endswith("."))
    text = NOTE + f"# Events\n\n{len(every)} events on the VISE event bus. What they carry is described in [PLUGINS.md](../PLUGINS.md) and, for other mods, in [API.md](../API.md).\n\n" \
        "| Event | Sent by | Heard by |\n| --- | --- | --- |\n"
    for event in every:
        text += f"| `{event}` | {files(sent[event]) or 'other mods or nobody'} | {files(heard[event]) or 'other mods'} |\n"
    return text


def storage():
    keys = collections.defaultdict(lambda: [set(), set()])
    for path in LUAU:
        source = path.read_text(encoding="utf-8")
        for verb, key in re.findall(r'(?:store|vise\.storage)\.(get|set)\(\s*"([\w.]+)"', source) + \
                [("get", k) for k in re.findall(r'\bload_num\("(\w+)"', source)]:
            keys[key][verb == "set"].add(name(path))
    text = NOTE + f"# Saved values\n\n{len(keys)} values in `scripts/.data/vcpdfr.json`. VISE names the file after the script. The launcher reads and writes some of them too " \
        "(`installer/Installer.cs`).\n\n| Value | Read in | Written in |\n| --- | --- | --- |\n"
    for key in sorted(keys):
        text += f"| `{key}` | {files(keys[key][0]) or '-'} | {files(keys[key][1]) or '-'} |\n"
    return text


def above(lines, at):
    """The comment that ends right above line `at`, as one text."""
    found = []
    while at > 0 and lines[at - 1].strip().startswith("--"):
        at -= 1
        found.insert(0, lines[at].strip().lstrip("-").strip())
    return " ".join(line for line in found if line)


def modules():
    text = NOTE + "# Modules\n\nEvery module gets the shared tables `C` (settings) and `V` (functions and state) from `vcpdfr.luau`. " \
        "Listed are the functions it puts into `V`, so other modules can call them. The descriptions are the comments of the code, partly in French.\n"
    total = 0
    for path in LUAU:
        lines = path.read_text(encoding="utf-8").split("\n")
        head = []
        for line in lines:
            if not line.startswith("--"):
                break
            head.append(line.lstrip("-").strip())
        text += f"\n## `{name(path)}`\n\n{cell(' '.join(head))}\n"
        rows = []
        for i, line in enumerate(lines):
            m = re.match(r"\s*function V\.(\w+)(\(.*)$", line) or re.match(r"\s*V\.(\w+) = function(\(.*)$", line)
            if m:
                rows.append(f"| `{m[1]}{cell(re.sub(r' *(--.*)?$', '', m[2]))}` | {cell(above(lines, i))} |")
        total += len(rows)
        if rows:
            text += "\n| Function | What it does |\n| --- | --- |\n" + "\n".join(rows) + "\n"
    return text.replace("# Modules\n", f"# Modules\n\n{len(LUAU)} modules, {total} shared functions.\n", 1)


def settings():
    text, total = "", 0
    for path in LUAU:
        lines = path.read_text(encoding="utf-8").split("\n")
        rows, i = [], 0
        while i < len(lines):
            m = re.match(r"\s*(C\.[A-Z]\w*(?:, C\.[A-Z]\w*)*) = (.*)$", lines[i])
            if not m:
                i += 1
                continue
            at, value = i, m[2]
            depth = lambda t: sum(t.count(c) for c in "{(") - sum(t.count(c) for c in "})")
            code = lambda t: re.sub(r"\s*--(?!\[).*$", "", t)
            whole = code(value)
            while depth(whole) > 0 and i + 1 < len(lines):
                i += 1
                whole += " " + code(lines[i]).strip()
            i += 1
            if whole.startswith(("function", "if ", "(")) or "require(" in whole:
                continue
            note = re.search(r"--\s*(.+)$", value)
            names = m[1].replace("C.", "").split(", ")
            parts = whole.split(", ") if len(names) > 1 else [whole]
            if len(names) > 1 and len(parts) != len(names):
                parts = [whole] * len(names)
            for n, name_ in enumerate(names):
                shown = parts[n].strip()
                shown = shown if len(shown) <= 70 else shown[:67] + "..."
                what = (note[1] if note else "") or (above(lines, at) if n == 0 else "")
                what = what if len(what) <= 220 else what[:217] + "..."
                rows.append(f"| `{name_}` | `{cell(shown)}` | {cell(what)} |")
        total += len(rows)
        if rows:
            text += f"\n## `{name(path)}`\n\n| Setting | Default | Meaning |\n| --- | --- | --- |\n" + "\n".join(rows) + "\n"
    return NOTE + f"# Settings\n\n{total} values you can change in `scripts/lib/vcpdfr_custom/settings.luau`, see [CUSTOMIZE.md](../CUSTOMIZE.md). " \
        "Distances are in metres (`_M`), times in seconds (`_S`), angles in radians. Long numbers such as `0x...` are identifiers of the game: leave them alone. " \
        "The descriptions are the comments of the code, partly in French.\n" + text


pages = {"SETTINGS.md": settings(), "NATIVES.md": natives(), "EVENTS.md": events(), "STORAGE.md": storage(), "MODULES.md": modules()}
stale = [p for p, text in pages.items() if not (OUT / p).exists() or (OUT / p).read_text(encoding="utf-8") != text]
if "--check" in sys.argv:
    if stale:
        raise SystemExit("Out of date, run tools/build-reference.py: " + ", ".join(stale))
else:
    OUT.mkdir(parents=True, exist_ok=True)
    for page, text in pages.items():
        (OUT / page).write_text(text, encoding="utf-8", newline="\n")
print("reference:", ", ".join(f"{p} {len(t) // 1024} KB" for p, t in pages.items()))
