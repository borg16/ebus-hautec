#!/usr/bin/env python3
"""Estimate WP2 (ground-source compressor) runs from house power and compare
them with the HK2 mixer bits and stage2Enable from VictoriaMetrics.

A WP2 run is a step of more than +1.1 kW in senec_ENERGY_GUI_HOUSE_POW
followed by a step of more than -1.1 kW within 3 h, ignoring steps within
150 s of a Burner1 flame edge (K1) and runs shorter than 8 min.

Usage: analyze_wp2_cycling.py START END   (ISO times, e.g. 2026-12-13T00:00:00+01:00)
"""
import bisect
import collections
import datetime as dt
import json
import sys
import urllib.parse
import urllib.request

VM = "http://raspi:8428/api/v1/export"
QUERIES = {
    "flag5": 'ebus_flag5_value{topic="ebusd/Broadcast/OperatingStatus_1101"}',
    "mclose": 'ebus_mixer_close_value{topic="ebusd/Broadcast/OperatingStatus_1101"}',
    "stage2": 'ebus_stage2enable_value{topic="ebusd/Broadcast/OperatingStatus_1100"}',
    "flame1": 'ebus_flame_value{topic=~".*Feuerungsautomat1.*"}',
    "house": "senec_ENERGY_GUI_HOUSE_POW",
}
STEP_W = 1100
FLAME_WINDOW_S = 150
MAX_RUN_S = 3 * 3600
MIN_RUN_S = 8 * 60


def fetch(query, start, end):
    data = urllib.parse.urlencode({"match[]": query, "start": start, "end": end}).encode()
    lines = urllib.request.urlopen(VM, data).read().decode().split("\n")
    series = [json.loads(line) for line in lines if line.strip()]
    if len(series) != 1:
        sys.exit(f"{query}: expected one series, got {len(series)}")
    s = series[0]
    return [t / 1000 for t in s["timestamps"]], s["values"]


def day(t):
    return dt.datetime.fromtimestamp(t).strftime("%Y-%m-%d")


def on_runs(times, values):
    """(start, end) of every interval in which the bit is 1."""
    runs, start = [], None
    for t, v in zip(times, values):
        if v == 1 and start is None:
            start = t
        elif v != 1 and start is not None:
            runs.append((start, t))
            start = None
    if start is not None:
        runs.append((start, times[-1]))
    return runs


def state(t, times, values):
    i = bisect.bisect_right(times, t) - 1
    return int(values[i]) if i >= 0 else None


def pct(sorted_values, p):
    return sorted_values[min(len(sorted_values) - 1, int(p * len(sorted_values)))]


def main():
    start, end = sys.argv[1], sys.argv[2]
    d = {k: fetch(q, start, end) for k, q in QUERIES.items()}

    print("Bits: Einschaltflanken und Stunden pro Tag")
    for k in ("flag5", "mclose", "stage2"):
        runs = on_runs(*d[k])
        n, h = collections.Counter(), collections.defaultdict(float)
        for a, b in runs:
            n[day(a)] += 1
            h[day(a)] += (b - a) / 3600
        print(f"  {k}:", {x: (n[x], round(h[x], 1)) for x in sorted(n)})

    ht, hv = d["house"]
    ft, fv = d["flame1"]
    flame_edges = [ft[i] for i in range(1, len(ft)) if fv[i] != fv[i - 1]]

    def near_flame(t):
        i = bisect.bisect_left(flame_edges, t - FLAME_WINDOW_S)
        return i < len(flame_edges) and flame_edges[i] <= t + FLAME_WINDOW_S

    ups, downs = [], []
    for i in range(1, len(ht)):
        if near_flame(ht[i]):
            continue
        step = hv[i] - hv[i - 1]
        if step > STEP_W:
            ups.append(ht[i])
        elif step < -STEP_W:
            downs.append(ht[i])
    first_up = {}
    for u in ups:
        j = bisect.bisect_right(downs, u)
        if j < len(downs) and downs[j] - u < MAX_RUN_S:
            first_up.setdefault(downs[j], u)
    runs = sorted((u, dn) for dn, u in first_up.items() if dn - u >= MIN_RUN_S)
    if not runs:
        sys.exit("no WP2 runs found")

    n, h = collections.Counter(), collections.defaultdict(float)
    for u, dn in runs:
        n[day(u)] += 1
        h[day(u)] += (dn - u) / 3600
    print("\nWP2-Läufe aus Hausleistung")
    print("  Starts/Tag:", dict(sorted(n.items())))
    print("  h/Tag:", {x: round(h[x], 1) for x in sorted(h)})
    dur = sorted((dn - u) / 60 for u, dn in runs)
    print(f"  Laufdauer min: n={len(dur)} p10 {pct(dur, .1):.0f} median {pct(dur, .5):.0f} p90 {pct(dur, .9):.0f}")
    for a, b in ((8, 15), (15, 16), (16, 21), (21, 30), (30, 60), (60, 1e9)):
        print(f"    {a}–{b if b < 1e9 else '∞'} min: {sum(a <= x < b for x in dur)}")
    gaps = sorted((runs[i + 1][0] - runs[i][1]) / 60 for i in range(len(runs) - 1))
    if gaps:
        print(f"  Pause min: p10 {pct(gaps, .1):.0f} median {pct(gaps, .5):.0f} p90 {pct(gaps, .9):.0f}")

    st, sv = d["stage2"]
    falls = [st[i] for i in range(1, len(st)) if sv[i - 1] == 1 and sv[i] == 0]
    print(f"  stage2Enable=1 beim Start: {sum(state(u + 30, st, sv) == 1 for u, _ in runs)}/{len(runs)}")
    print(f"  stage2Enable fällt ±3 min um Stopp: "
          f"{sum(any(abs(f - dn) < 180 for f in falls) for _, dn in runs)}/{len(runs)}")


if __name__ == "__main__":
    main()
