#!/usr/bin/env python3
"""Summarise Lantern Drift playtest telemetry, grouped by experimental condition.

Usage:
    python3 tools/analyze_telemetry.py path/to/telemetry_dir_or_files...
    python3 tools/analyze_telemetry.py ~/Library/Application\ Support/Godot/app_userdata/Lantern\ Drift/telemetry

Prints one row per condition (tuning / director / feedback) with the measures the
playtest protocol asks about. Standard library only.
"""
import json
import statistics
import sys
from collections import defaultdict
from pathlib import Path


def load_runs(paths):
    files = []
    for p in map(Path, paths):
        files.extend(sorted(p.glob("*.jsonl")) if p.is_dir() else [p])
    runs = []
    for f in files:
        events = []
        for line in f.read_text().splitlines():
            line = line.strip()
            if line:
                try:
                    events.append(json.loads(line))
                except json.JSONDecodeError:
                    print(f"warning: bad line in {f.name}", file=sys.stderr)
        if events and events[0].get("e") == "run_started":
            runs.append((f.name, events))
    return runs


def summarise(events):
    start = events[0]
    death = next((e for e in events if e["e"] == "player_died"), None)
    last_t = events[-1]["t"]
    waves_cleared = sum(1 for e in events if e["e"] == "wave_cleared")
    pulses = [e for e in events if e["e"] == "pulse"]
    minutes = max(last_t / 60.0, 1e-6)
    return {
        "condition": (start.get("tuning"), start.get("director"), start.get("feedback")),
        "finished": death is not None,
        "waves_cleared": waves_cleared,
        "seconds": death["survived"] if death else last_t,
        "hits_per_min": sum(1 for e in events if e["e"] == "player_hit") / minutes,
        "pulses_per_min": len(pulses) / minutes,
        "shades_per_pulse": (sum(e["hits"] for e in pulses) / len(pulses)) if pulses else 0.0,
        "denied_low_light": sum(1 for e in events if e["e"] == "pulse_denied" and e.get("reason") == "low_light"),
        "upgrades": [e["id"] for e in events if e["e"] == "upgrade"],
    }


def fmt(values):
    if not values:
        return "-"
    if len(values) == 1:
        return f"{values[0]:.2f}"
    return f"{statistics.mean(values):.2f} (sd {statistics.stdev(values):.2f})"


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 1
    runs = load_runs(argv[1:])
    if not runs:
        print("No runs found.")
        return 1
    groups = defaultdict(list)
    for name, events in runs:
        groups[summarise(events)["condition"]].append(summarise(events))

    cols = ["waves_cleared", "seconds", "hits_per_min", "pulses_per_min", "shades_per_pulse", "denied_low_light"]
    print(f"{len(runs)} runs\n")
    print("| tuning | director | feedback | n | " + " | ".join(cols) + " |")
    print("|" + "---|" * (len(cols) + 4))
    for (tuning, director, feedback), rows in sorted(groups.items(), key=lambda kv: str(kv[0])):
        cells = [fmt([float(r[c]) for r in rows]) for c in cols]
        print(f"| {tuning} | {director} | {feedback} | {len(rows)} | " + " | ".join(cells) + " |")

    print("\nUpgrade picks (all runs):")
    counts = defaultdict(int)
    for rows in groups.values():
        for r in rows:
            for u in r["upgrades"]:
                counts[u] += 1
    for upgrade, n in sorted(counts.items(), key=lambda kv: -kv[1]):
        print(f"  {upgrade}: {n}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
