"""Usage: python percent.py <package root> <output of percent.R>

Compares crapper's coverage percentage of every function with the one worked
out in R. Exits 1 on a difference, or when there was nothing covered to compare.
"""

import sys
from pathlib import Path

from common import functions, rows

from crapper.coverage import load_bundle

root = Path(sys.argv[1])
bundle = load_bundle(root)
real = {}
for file, first, last, percent in (row for row in rows(sys.argv[2]) if len(row) == 4):
    real.setdefault((file, int(first), int(last)), float(percent))
same = covered = 0
different = []
for file, function in functions(root):
    mine = bundle.percent_for(function) or 0
    theirs = real[file, function.start_line, function.end_line]
    covered += theirs > 0
    if abs(mine - theirs) < 0.01:
        same += 1
    else:
        different.append((file, function.start_line, function.name, round(mine, 2), theirs))
print(f"{root.name}: same percentage {same}, different {len(different)}, above zero {covered}")
for row in different[:10]:
    print("  DIFFERENT", row)
sys.exit(0 if covered and not different else 1)
