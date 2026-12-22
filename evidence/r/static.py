"""Usage: python static.py <package root> <output of static.R> [skipped contexts to list]

Compares the first line, last line, and complexity of every function with R's
parser. Exits 1 when crapper reports one R does not.
"""

import sys
from collections import Counter
from pathlib import Path

from common import functions, rows

root = Path(sys.argv[1])
listed = int(sys.argv[3]) if len(sys.argv) > 3 else 6
mine = Counter((name, f.start_line, f.end_line, f.complexity) for name, f in functions(root))
real = rows(sys.argv[2])
truth = Counter((file, int(first), int(last), int(cc)) for file, first, last, cc, _context in real)
wrong = mine - truth
skipped = truth - mine
print(
    f"{root.name}: R parses {truth.total()} outermost functions, crapper scores {mine.total()}, "
    f"wrong lines or complexity {wrong.total()}, skipped {skipped.total()}"
)
for row in list(wrong)[:10]:
    print("  WRONG", row)
contexts = Counter()
for file, first, last, cc, context in real:
    if (file, int(first), int(last), int(cc)) in skipped:
        contexts[" < ".join(context.split(" < ")[:2])] += 1
for context, count in contexts.most_common(listed):
    print(f"  skipped {count:4d}  {context}")
sys.exit(1 if wrong else 0)
