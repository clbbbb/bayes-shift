"""Reproduce an offline capacity sensitivity check on the R datasets Nile series.

Reference: https://stat.ethz.ch/R-manual/R-devel/library/datasets/html/Nile.html
The CSV stays in memory. No third-party data is bundled.
"""
import csv
import hashlib
import statistics
import subprocess
import urllib.request
from pathlib import Path

URL = "https://raw.githubusercontent.com/vincentarelbundock/Rdatasets/master/csv/datasets/Nile.csv"
with urllib.request.urlopen(URL, timeout=30) as response:
    data = response.read()
if hashlib.sha256(data).hexdigest() != "d0452bea38c61e796a4eeb950bf91d20fb5c7f13d5822eadf5990fe54f9c8d07":
    raise ValueError("Nile CSV changed; inspect the source before rerunning")
records = list(csv.DictReader(data.decode().splitlines()))
assert [int(r["time"]) for r in records] == list(range(1871, 1971))
values = [float(r["value"]) for r in records]
mean, sd = statistics.mean(values[:20]), statistics.stdev(values[:20])
cli = Path(__file__).parent / "_build/js/debug/build/cmd/flow/flow.js"
output = subprocess.check_output(["node", cli, *[str((v-mean)/sd) for v in values]], text=True)
scores = {8: [], 32: [], 128: []}
for cap, idx, probability in csv.reader(output.splitlines()):
    series = scores[int(cap)]
    assert int(idx) == len(series) and 0 <= float(probability) <= 1
    series.append(float(probability))
for cap, series in scores.items():
    assert len(series) == 100
    peak = max(range(20, 100), key=series.__getitem__)
    mae = statistics.mean(abs(a-b) for a,b in zip(series[20:], scores[128][20:]))
    print(f"capacity={cap} peak_year={1871+peak} mean_abs_probability_delta={mae:.8f}")
