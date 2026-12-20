#!/usr/bin/env python3
"""Poll the HK2 mixer command 01-21 HK2 (P01_21_HK2: +100 open, 0 none,
-100 close) with ebusctl at a fixed interval and append it to a CSV file.

Each read is a single read request from ebusd (master 31) to the controller
(15); nothing is written. -f forces a bus read instead of a cached value.

Usage: poll_hk2_mixer.py UNTIL OUT.csv [--interval SECONDS]
       UNTIL is a local time HH:MM:SS today, e.g. 12:12:00.
"""
import argparse
import csv
import datetime as dt
import os
import subprocess
import time


def read_once():
    try:
        r = subprocess.run(["ebusctl", "read", "-f", "-c", "15", "P01_21_HK2", "wert"],
                           capture_output=True, text=True, timeout=10)
        out = (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return None, "timeout"
    try:
        return int(out), ""
    except ValueError:
        return None, out.replace("\n", " ")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("until")
    ap.add_argument("out")
    ap.add_argument("--interval", type=float, default=5.0)
    a = ap.parse_args()
    end = dt.datetime.combine(dt.date.today(), dt.time.fromisoformat(a.until))
    new = not os.path.exists(a.out)
    with open(a.out, "a", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["time", "unix", "p01_21_hk2", "error"])
        nxt = time.time()
        while dt.datetime.now() < end:
            t = time.time()
            value, err = read_once()
            w.writerow([dt.datetime.fromtimestamp(t).isoformat(timespec="milliseconds"),
                        f"{t:.3f}", "" if value is None else value, err])
            f.flush()
            nxt += a.interval
            time.sleep(max(0.0, nxt - time.time()))


if __name__ == "__main__":
    main()
