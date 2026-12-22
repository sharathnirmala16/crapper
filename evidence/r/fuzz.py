"""Usage: python fuzz.py [seconds] [seed] [packages directory]

Reads random cuts of real R files. Broken code must never stop the reader.
Exits 1 on a crash, and prints the shortest input for each kind.
"""

import random
import sys
import time
import traceback
from pathlib import Path

from crapper.languages.r import functions_in_source

seconds = float(sys.argv[1]) if len(sys.argv) > 1 else 40
seed = int(sys.argv[2]) if len(sys.argv) > 2 else 7
packages = Path(sys.argv[3] if len(sys.argv) > 3 else "/packages")
random.seed(seed)
sources = [
    path.read_text(encoding="utf-8", errors="replace")
    for path in sorted(packages.glob("*/R/*.[Rr]"))
    if 0 < path.stat().st_size < 60000
]
crashes: dict[str, str] = {}
count = 0
stop = time.monotonic() + seconds
while time.monotonic() < stop:
    source = random.choice(sources)
    start = random.randrange(len(source))
    cut = source[start : start + random.randrange(20, 1500)]
    if random.random() < 0.5:
        at = random.randrange(len(cut))
        cut = cut[:at] + random.choice("(){}[],=\"'`<-|&%\\") + cut[at + 1 :]
    count += 1
    try:
        functions_in_source(cut, "R/x.R", "/p")
    except Exception:
        kind = " | ".join(line.strip() for line in traceback.format_exc().splitlines()[-3:])
        if kind not in crashes or len(cut) < len(crashes[kind]):
            crashes[kind] = cut
print(f"fuzz: seed {seed}, {count} inputs, {len(crashes)} kinds of crash")
for kind, cut in crashes.items():
    print(" ", kind, "\n   ", repr(cut[:300]))
sys.exit(1 if crashes else 0)
