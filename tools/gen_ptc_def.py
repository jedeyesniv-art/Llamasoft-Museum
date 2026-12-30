"""Makes src/pcvm/ptc.def and src/pcvm/ptc_stubs.inc for our OpenPTC stand-in (pcvm).

Deflex and Hover Bovver 2 (Llamasoft, PC 2000) import ptc.dll BY ORDINAL, so ours keeps the original's ordinals:
src/pcvm/ptc_ordinals.txt is the original's export table ("<ordinal> _<name>@<arg bytes>", from dumpbin /exports).
Every function pcvm.cpp defines (PTC_API <type> ptc_...) is ours; the rest get a stub that returns 0 and pops its
arguments (stdcall). Run again after adding a function to pcvm.cpp:  python tools/gen_ptc_def.py
"""
import pathlib
import re

src = pathlib.Path(__file__).resolve().parent.parent / "src" / "pcvm"
rows = []
for line in (src / "ptc_ordinals.txt").read_text().splitlines():
    if not line.strip():
        continue
    o, n = line.split()
    m = re.fullmatch(r"_(\w+)@(\d+)", n)
    rows.append((int(o), m.group(1), int(m.group(2))))
ours = set(re.findall(r"PTC_API\s+[\w\s\*]+?\b(ptc_\w+)\s*\(", (src / "pcvm.cpp").read_text()))

with open(src / "ptc.def", "w", newline="\n") as f:
    f.write("; made by tools/gen_ptc_def.py - the original ptc.dll's ordinals (the games import by ordinal)\n")
    f.write("LIBRARY ptc\nEXPORTS\n")
    for o, n, b in sorted(rows):
        f.write(f"  {n} @{o}\n")
with open(src / "ptc_stubs.inc", "w", newline="\n") as f:
    f.write("// made by tools/gen_ptc_def.py: the OpenPTC functions the games never call (return 0)\n")
    for o, n, b in sorted(rows, key=lambda r: r[1]):
        if n not in ours:
            f.write(f"PTC_STUB{b // 4}({n})\n")
with open(src.parent / "pocketpc" / "ptc_table.inc", "w", newline="\n") as f:   # (src/pocketpc: the same games without Windows)
    f.write("// made by tools/gen_ptc_def.py: ptc.dll's ordinals, names and argument bytes\n")
    for o, n, b in sorted(rows):
        f.write(f'{{{o}, "{n}", {b}}},\n')
missing = sorted(ours - {n for _, n, _ in rows})
print(f"{len(rows)} exports, {len(ours)} ours, {len(rows) - len(ours & {n for _, n, _ in rows})} stubs"
      + (f"; NOT IN THE TABLE: {missing}" if missing else ""))
