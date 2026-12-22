"""Usage: python names.py <package root> <output of names.R>

Compares crapper's class and function names with the loaded package. A name
that is only `name <- other` holds no function of its own, so it is set aside.
The rest is listed for reading: a loaded package also holds functions made
while it was built, which have no source to score.
"""

import re
import sys
from pathlib import Path

from common import functions, r_files, rows

root = Path(sys.argv[1])
mine = set()
for file, function in functions(root):
    module = f"{root.name}.{Path(file).stem}"
    mine.add((function.namespace[len(module) + 1 :], function.name))
real = {(row[0], row[1]) for row in rows(sys.argv[2]) if len(row) == 2}
source = "\n".join(p.read_text(encoding="utf-8", errors="replace") for p in r_files(root))


def is_alias(name: str) -> bool:
    quoted = rf"[`\"']?{re.escape(name)}[`\"']?"
    return bool(re.search(rf"(?m){quoted}\s*(<-|=)\s*(?!function)(\n\s*)?[`\w.:$<\"\[(]", source))


# R6 makes `clone` and `.__Class__method`, and ggproto makes `super`.
made = re.compile(r"clone|super|\.__.*")
left = sorted(
    key
    for key in real - mine
    if not made.fullmatch(key[1]) and (key[0] or not is_alias(key[1]))
)
print(
    f"{root.name}: loaded {len(real)}, crapper {len(mine)}, same name and class {len(real & mine)}, "
    f"loaded only {len(left)} besides aliases and generated names"
)
print("  loaded only:", ", ".join(f"{c or '-'}:{n}" for c, n in left[:12]) or "none")
