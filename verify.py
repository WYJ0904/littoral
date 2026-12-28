"""Read-only integrity and timing check for a Littoral release. Python 3.10+."""
from pathlib import Path
from hashlib import sha256
import csv
import json
from math import ceil
from zipfile import ZipFile

base = Path(__file__).resolve().parent
root = base

def require(ok, label):
    if not ok:
        raise ValueError(label)

def relative(p):
    return p.relative_to(root).as_posix()

def check_manifest():
    manifest = root / "SHA256SUMS.txt"
    listed = {}
    for line in manifest.read_text(encoding="utf-8").splitlines():
        digest, name = line.split("  ", 1)
        path = (root / name).resolve()
        require(path.is_relative_to(root) and path.is_file(), name)
        require(name not in listed and sha256(path.read_bytes()).hexdigest() == digest, name)
        listed[name] = digest
    return len(listed)

def check_zip():
    pack, = root.glob("Littoral-*.zip")
    source = root if (root / "shaders").is_dir() else root / "source"
    files = [p for p in (source / "shaders").rglob("*") if p.is_file()]
    with ZipFile(pack) as z:
        require(z.testzip() is None, "bad ZIP")
        require(len(files) == len(z.namelist()), "source vs ZIP count")
        for file in files:
            require(z.read(file.relative_to(source).as_posix()) == file.read_bytes(), relative(file))
    return len(files)

def percentile(sorted_ms, fraction):
    t = fraction * (len(sorted_ms) - 1)
    i = int(t)
    return sorted_ms[i] + (t-i) * (sorted_ms[ceil(t)] - sorted_ms[i])

def check_timings(check_captures=True):
    ev = root / "evidence"
    observations = json.loads((ev / "observations.json").read_text(encoding="utf-8"))
    with (ev / "performance.csv").open(encoding="utf-8-sig",newline="") as f:
        runs = list(csv.DictReader(f))
    require({r["scene"] for r in runs} == {p.stem for p in (ev / "frames").glob("*.csv")}, "frames list")
    total = 0
    for row in runs:
        name = row["scene"]
        ticks = []
        elapsed = 0
        for marker in ("begin","measured"):
            info = observations[name][marker]
            require((info["size"],info["rd"],info["iris"]) == ("1920x1080","16","true"), name + " settings")
        with (ev / "frames" / (name + ".csv")).open(newline="") as f:
            for i, sample in enumerate(csv.DictReader(f), 1):
                interval = int(sample["interval_ns"])
                elapsed += interval
                require(interval > 0 and elapsed == int(sample["elapsed_ns"]), name + " timing")
                require(int(sample["gui"]) == 0, name + " menu present")
                require(int(sample["rendered"]) == i == int(sample["presented"]), name + " counter")
                ticks.append(interval)
        n = len(ticks)
        require(n == int(row["frames"]) == int(row["world_renders"]) == int(row["present_calls"]), name)
        times = sorted(ns / 1e6 for ns in ticks)
        worst = times[-ceil(n * .01):]
        stats = {"seconds":elapsed/1e9, "render_fps":1e9*n/elapsed, "present_fps":1e9*n/elapsed,
                 "max_ms":times[-1], "p50_ms":percentile(times,.50), "p95_ms":percentile(times,.95),
                 "p99_ms":percentile(times,.99), "slowest_1pct_fps":1000*len(worst)/sum(worst)}
        for key,value in stats.items():
            require(abs(float(row[key])-value) <= (.00051 if key == "seconds" else .0051), name + " " + key)
        require(sum(t>33.333333 for t in times) == int(row["over33ms"]), name + " long frames")
        require(sum(t>50 for t in times) == int(row["over50ms"]), name + " long frames")
        total += n
    captures = {name for name,record in observations.items() if "capture" in record}
    if check_captures:
        require(captures == {p.stem for p in (ev / "screenshots").glob("*.png")}, "capture log")
    return len(runs), total, len(captures)

if __name__ == "__main__":
    import sys
    if len(sys.argv) == 1:
        print("Timing runs / frames / recorded captures:", check_timings(False))
        if list(root.glob("Littoral-*.zip")):
            print("Shader files matched:", check_zip())
        raise SystemExit()
    base = Path(sys.argv[1]).resolve()
    releases = sorted(p for p in base.glob("Littoral-*") if p.is_dir())
    require(releases, "Place verify.py beside the release folders.")
    for root in releases:
        print(root.name)
        print("Manifest entries:", check_manifest())
        print("Shader files matched:", check_zip())
        print("Timing runs / frames / captures:", check_timings())
