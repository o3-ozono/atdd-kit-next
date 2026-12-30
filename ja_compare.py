"""Compare the rebuilt Japanese files with the edited ones, without the link targets."""
import re, sys, difflib
out, new = sys.argv[1:3]
strip = lambda p: [re.sub(r"\]\([^)]*\)", "]", l) for l in open(p, encoding="utf-8").read().split("\n")]
for n in sys.argv[3:]:
    d = [l for l in difflib.unified_diff(strip(f"{out}/{n}.ja.md"), strip(f"{new}/{n}.ja.md"), lineterm="", n=0) if not l.startswith(("---", "+++", "@@"))]
    print(n, "different lines:", len(d))
    for l in d[:12]: print("   ", l[:170])
