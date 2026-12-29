"""Validate the actual Node command-line protocol and grid summary."""
import csv
from pathlib import Path
import subprocess

root = Path("_build/js/debug/build/cmd")
stream = ["node", root / "stream/stream.js"]
for args, data in [([], "0.2\n-2.5\n3"), (["count"], "1\r\n0\r\n10\r\n")]:
    # Binary stdin keeps CRLF intact even on Windows (no CRCRLF translation).
    output = subprocess.check_output(stream + args, input=data.encode("ascii")).decode("utf8")
    rows = list(csv.DictReader(output.splitlines()))
    assert [int(r["step"]) for r in rows] == [1, 2, 3]
    for r in rows:
        assert 0 <= float(r["change_probability"]) <= 1
        assert 0 <= int(r["map_run_length"]) <= int(r["step"])
bad = subprocess.run(stream + ["count"], input="2\n-1\n4\n", capture_output=True, text=True)
assert bad.returncode == 2 and "line 2" in bad.stderr
assert len(bad.stdout.splitlines()) == 2
output = subprocess.check_output(["node", root / "evaluate/evaluate.js"], text=True)
rows = list(csv.DictReader(output.splitlines()))
assert len(rows) == 10 and rows[-1]["kind"] == "best"
grid = rows[:-1]
assert len({(r["hazard"], r["threshold"]) for r in grid}) == 9
assert rows[-1]["plan"] == max(grid, key=lambda r: float(r["f1"]))["plan"]
