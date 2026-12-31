"""Write the points of the zone map in the police computer from the places dispatch uses.

Usage: python tools/build-map.py [--check]
scripts/lib/vcpdfr/missions/places.luau -> plugins-source/vcpdfr_core/web/map.js
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "plugins-source/vcpdfr_core/web/map.js"
places = re.findall(r'\{ "[^"]+", (-?\d+), (-?\d+), -?\d+, "\w+"', (ROOT / "scripts/lib/vcpdfr/missions/places.luau").read_text(encoding="utf-8"))
text = '"use strict";\n// Written by tools/build-map.py: where shops, banks and bars stand, in tens of metres. They draw the shape of Leonida.\n'
text += "const PLACES = [" + ",".join(f"[{round(int(x) / 10)},{round(int(y) / 10)}]" for x, y in places) + "];\n"
if "--check" in sys.argv:
    if OUT.read_text(encoding="utf-8") != text:
        sys.exit("map.js is not up to date: python tools/build-map.py")
else:
    OUT.write_text(text, encoding="utf-8", newline="\n")
print(f"map: {len(places)} places")
