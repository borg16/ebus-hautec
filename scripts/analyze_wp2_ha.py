#!/usr/bin/env python3
"""WP2 (ground-source compressor K3) runs from Home Assistant, compared with
the ebus broadcast bits in VictoriaMetrics.

Runs come from binary_sensor.wp_kompressor_2_3_phasig (Shelly Pro 3EM,
phase C > 200 W). K1 and DHW state come from the corresponding HA binary
sensors, stage2Enable and the return temperature from VictoriaMetrics.

The HA token is read from ~/.config/ha-token and never printed.

Usage: analyze_wp2_ha.py START END   (ISO times with offset,
       e.g. 2026-12-05T00:00:00+01:00 2026-12-20T00:00:00+01:00)
"""
import bisect
import collections
import datetime as dt
import json
import os
import statistics
import sys
import urllib.parse
import urllib.request

HA = "http://homeassistant.lan:8123"
VM = "http://raspi:8428/api/v1/export"
K2 = "binary_sensor.wp_kompressor_2_3_phasig"
K1 = "binary_sensor.wp_kompressor_1_1_phasig"
WW = "binary_sensor.wp_warmwasserbereitung"
VM_QUERIES = {
    "stage2": 'ebus_stage2enable_value{topic="ebusd/Broadcast/OperatingStatus_1100"}',
    "twr": 'ebus_heatpumpreturntemperature_value{topic="ebusd/Broadcast/TemperatureValues_1000"}',
}
BINS = ((0, 15.5), (15.5, 16.5), (16.5, 18), (18, 20), (20, 22), (22, 30), (30, 60), (60, None))


def ha_history(entities, start, end):
    token = open(os.path.expanduser("~/.config/ha-token")).read().strip()
    q = urllib.parse.urlencode({
        "end_time": end, "filter_entity_id": ",".join(entities),
        "minimal_response": "", "no_attributes": "",
    })
    req = urllib.request.Request(f"{HA}/api/history/period/{urllib.parse.quote(start)}?{q}",
                                 headers={"Authorization": f"Bearer {token}"})
    data = json.load(urllib.request.urlopen(req, timeout=120))
    return {s[0]["entity_id"]: s for s in data if s}


def on_runs(states, end_ts):
    runs, on = [], None
    for s in states:
        t = dt.datetime.fromisoformat(s["last_changed"]).timestamp()
        if s["state"] == "on" and on is None:
            on = t
        elif s["state"] != "on" and on is not None:
            runs.append((on, t))
            on = None
    if on is not None:
        runs.append((on, end_ts))
    return runs


def vm_series(query, start, end):
    data = urllib.parse.urlencode({"match[]": query, "start": start, "end": end}).encode()
    lines = [l for l in urllib.request.urlopen(VM, data).read().decode().split("\n") if l.strip()]
    if not lines:
        return [], []
    s = json.loads(lines[0])
    return [t / 1000 for t in s["timestamps"]], s["values"]


def main():
    start, end = sys.argv[1], sys.argv[2]
    t0, t1 = dt.datetime.fromisoformat(start).timestamp(), dt.datetime.fromisoformat(end).timestamp()
    hist = ha_history([K2, K1, WW], start, end)
    k2 = [r for r in on_runs(hist[K2], t1) if r[0] >= t0]
    k1, ww = on_runs(hist[K1], t1), on_runs(hist[WW], t1)
    if not k2:
        sys.exit("no WP2 runs")
    vm = {k: vm_series(q, start, end) for k, q in VM_QUERIES.items()}
    # Since 2026-12-19 23:51 ebusd publishes bits as "on"/"off", which Telegraf
    # does not store; take the end of the ebus comparison from the bit itself.
    vm_last = vm["stage2"][0][-1] if vm["stage2"][0] else t0

    def during(t, runs):
        return any(a <= t < b for a, b in runs)

    def state(t, key):
        T, V = vm[key]
        i = bisect.bisect_right(T, t) - 1
        return V[i] if i >= 0 and t <= vm_last else None

    def day(t):
        return dt.datetime.fromtimestamp(t).strftime("%d.%m.")

    print("Tag      Starts   h  in WW  Heizen  Median-Lauf min")
    rows = collections.defaultdict(list)
    for a, b in k2:
        rows[day(a)].append((a, b))
    for d, rs in rows.items():
        n_ww = sum(during(a + 1, ww) for a, _ in rs)
        print(f"{d}  {len(rs):>6} {sum(b - a for a, b in rs) / 3600:4.1f} {n_ww:>6} {len(rs) - n_ww:>7}"
              f"  {statistics.median((b - a) / 60 for a, b in rs):8.1f}")

    dur = [(b - a) / 60 for a, b in k2]
    print(f"\nLäufe {len(k2)}, Median {statistics.median(dur):.1f} min")
    for lo, hi in BINS:
        print(f"  {lo}–{hi or '∞'} min: {sum(lo <= x < (hi or 1e9) for x in dur)}")
    print(f"Starts mit laufendem K1: {sum(during(a + 1, k1) for a, _ in k2)}/{len(k2)}, "
          f"davon in WW: {sum(during(a + 1, ww) for a, _ in k2)}")
    gaps_ww, gaps_h = [], []
    for (a, b), (c, _) in zip(k2, k2[1:]):
        (gaps_ww if during(b + 1, ww) else gaps_h).append((c - b) / 60)
    if gaps_ww and gaps_h:
        print(f"Pause Median: nach Stopp in WW {statistics.median(gaps_ww):.0f} min, "
              f"sonst {statistics.median(gaps_h):.0f} min")

    covered = [r for r in k2 if r[1] + 90 <= vm_last]
    print(f"\nMit ebus-Daten (bis {dt.datetime.fromtimestamp(vm_last):%d.%m. %H:%M}): {len(covered)} Läufe")
    if covered:
        drop = [(a, b) for a, b in covered if state(b + 90, "stage2") == 0]
        print(f"  stage2Enable=1 beim Start: {sum(state(a + 60, 'stage2') == 1 for a, _ in covered)}/{len(covered)}")
        print(f"  stage2Enable=0 nach Stopp: {len(drop)}, davon kürzer als 15,5 min: "
              f"{sum((b - a) / 60 < 15.5 for a, b in drop)}")
        T, V = vm["twr"]
        hubs = collections.defaultdict(list)
        for a, b in covered:
            v = V[bisect.bisect_left(T, a - 60):bisect.bisect_right(T, b + 60)]
            if len(v) >= 3:
                hubs["WW" if during(a + 1, ww) else "Heizen"].append(max(v) - v[0])
        for k, h in hubs.items():
            h.sort()
            print(f"  Rücklaufhub {k}: Median {statistics.median(h):.1f} K, "
                  f"p10 {h[len(h) // 10]:.1f}, p90 {h[9 * len(h) // 10]:.1f}, n={len(h)}")


if __name__ == "__main__":
    main()
