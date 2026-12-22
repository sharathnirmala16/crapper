"""Usage: python ran.py <package root>

covr counts the calls of each function it traced. A function was called when,
and only when, crapper gives it more than 0%. Differences are listed for
reading: covr adds together the calls of functions that share a name in one
file, so a method that never ran can show the calls of another.
"""

import sys
from collections import defaultdict
from pathlib import Path

from common import functions

from crapper.coverage import load_bundle

root = Path(sys.argv[1])
bundle = load_bundle(root)
entries = defaultdict(list)
for file, function in functions(root):
    entries[file].append((function, bundle.percent_for(function) or 0))

calls = defaultdict(int)
outside = 0
file = None
names: list[int] = []
seen = 0
report = root / "target" / "coverage" / "r" / "lcov.info"
for line in report.read_text(encoding="utf-8").splitlines():
    if line.startswith("SF:"):
        file, names, seen = Path(line[3:]).name, [], 0
    elif line.startswith("FN:"):
        names.append(int(line[3:].split(",", 1)[0]))
    elif line.startswith("FNDA:") and file in entries:
        # covr repeats a name for methods, so the two records pair by order
        first, count = names[seen], int(line[5:].split(",", 1)[0])
        seen += 1
        held = [i for i, (f, _) in enumerate(entries[file]) if f.start_line <= first <= f.end_line]
        if len(held) == 1:
            calls[file, held[0]] += count
        else:
            outside += 1
same = 0
different = []
for (file, index), count in calls.items():
    function, percent = entries[file][index]
    if (count > 0) == (percent > 0):
        same += 1
    else:
        different.append(f"{file}:{function.start_line} {function.name} called {count}, {percent:.0f}%")
print(f"{root.name}: called and covered agree {same}, differ {len(different)}, not one entry {outside}")
for row in different[:10]:
    print("  differs", row)
