#!/usr/bin/env python3
"""One-time import of app/website activity from the Timer app
(~/Library/Application Support/Timer/activity) into 20minTrack's usage
store, for the days 20minTrack has no usage of its own.

- app segments are clipped to the Timer's presence (time at the Mac),
- browser app time where a website was recorded becomes "site:<domain>",
  matching how 20minTrack records browsers itself,
- existing 20minTrack usage files are never touched.

Quit 20minTrack first. Usage:  python3 Scripts/import_from_timer.py [--dry-run]
"""
import json
import os
import sys
import uuid

HOME = os.path.expanduser("~")
TIMER = f"{HOME}/Library/Application Support/Timer/activity"
TARGET = f"{HOME}/Library/Application Support/20minTrack/usage"
SKIP_BUNDLES = {"com.moritzthelen.twentymintrack"}


def subtract(spans, holes):
    """spans minus holes, both lists of (start, end)."""
    result = []
    for start, end in spans:
        pieces = [(start, end)]
        for h_start, h_end in holes:
            next_pieces = []
            for p_start, p_end in pieces:
                if h_end <= p_start or h_start >= p_end:
                    next_pieces.append((p_start, p_end))
                    continue
                if h_start > p_start:
                    next_pieces.append((p_start, h_start))
                if h_end < p_end:
                    next_pieces.append((h_end, p_end))
            pieces = next_pieces
        result += pieces
    return [p for p in result if p[1] - p[0] >= 1]


def intersect(spans, windows):
    result = []
    for start, end in spans:
        for w_start, w_end in windows:
            s, e = max(start, w_start), min(end, w_end)
            if e - s >= 1:
                result.append((s, e))
    return result


def segment(bundle_id, name, start, end, browser=None):
    s = {"id": str(uuid.uuid4()).upper(), "bundleID": bundle_id, "name": name, "start": start, "end": end}
    if browser:
        s["browserBundleID"] = browser
    return s


def convert(timer_segments):
    presence = [(s["start"], s["end"]) for s in timer_segments if "presence" in s["kind"]]
    sites = [s for s in timer_segments if "site" in s["kind"]]
    out = []
    for s in timer_segments:
        app = s["kind"].get("app")
        if not app or app["bundleID"] in SKIP_BUNDLES:
            continue
        spans = [(s["start"], s["end"])]
        # The browser's time spent on a recorded website belongs to the site row.
        holes = [(x["start"], x["end"]) for x in sites if x["kind"]["site"]["browserBundleID"] == app["bundleID"]]
        spans = subtract(spans, holes)
        if presence:
            spans = intersect(spans, presence)
        out += [segment(app["bundleID"], app["name"], a, b) for a, b in spans]
    for s in sites:
        domain = s["kind"]["site"]["domain"].lower().removeprefix("www.")
        spans = intersect([(s["start"], s["end"])], presence) if presence else [(s["start"], s["end"])]
        browser = s["kind"]["site"]["browserBundleID"]
        out += [segment("site:" + domain, domain, a, b, browser) for a, b in spans]
    return sorted(out, key=lambda x: x["start"])


def main():
    dry_run = "--dry-run" in sys.argv
    if not os.path.isdir(TIMER):
        sys.exit(f"No Timer activity found at {TIMER}")
    os.makedirs(TARGET, exist_ok=True)
    imported = 0
    for name in sorted(os.listdir(TIMER)):
        if not name.endswith(".json"):
            continue
        target = os.path.join(TARGET, name)
        if os.path.exists(target) and os.path.getsize(target) > 2:
            continue
        segments = convert(json.load(open(os.path.join(TIMER, name))))
        if not segments:
            continue
        hours = sum(s["end"] - s["start"] for s in segments) / 3600
        print(f"{name[:10]}: {len(segments)} segments, {hours:.1f} h")
        if not dry_run:
            json.dump(segments, open(target, "w"))
        imported += 1
    print(f"{'Would import' if dry_run else 'Imported'} {imported} day(s).")


if __name__ == "__main__":
    main()
