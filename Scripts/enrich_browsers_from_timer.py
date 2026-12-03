#!/usr/bin/env python3
"""Adds the browser to website segments recorded before 20minTrack stored
it, using the Timer app's activity (which recorded the browser of every
site): the Timer site segment of the same domain that overlaps most wins,
else the Timer browser app that was in front at that time. Segments with
no match stay as they are ("Browser" row). Only adds a field; never
removes or moves time.

Quit 20minTrack first. Usage:  python3 Scripts/enrich_browsers_from_timer.py [--dry-run]
"""
import json
import os
import sys

HOME = os.path.expanduser("~")
TIMER = f"{HOME}/Library/Application Support/Timer/activity"
USAGE = f"{HOME}/Library/Application Support/20minTrack/usage"
BROWSERS = {"com.apple.Safari", "com.google.Chrome", "company.thebrowser.Browser",
            "com.brave.Browser", "com.microsoft.edgemac", "org.mozilla.firefox", "com.operasoftware.Opera"}


def host(raw):
    raw = raw.lower()
    return raw[4:] if raw.startswith("www.") else raw


def overlap(a, b):
    return max(0, min(a["end"], b["end"]) - max(a["start"], b["start"]))


def best_browser(segment, timer):
    domain = host(segment["bundleID"][5:])
    sites = [t for t in timer if "site" in t["kind"] and host(t["kind"]["site"]["domain"]) == domain]
    scored = [(overlap(segment, t), t["kind"]["site"]["browserBundleID"]) for t in sites]
    if not any(score for score, _ in scored):
        apps = [t for t in timer if "app" in t["kind"] and t["kind"]["app"]["bundleID"] in BROWSERS]
        scored = [(overlap(segment, t), t["kind"]["app"]["bundleID"]) for t in apps]
    score, browser = max(scored, default=(0, None))
    return browser if score > 0 else None


def main():
    dry_run = "--dry-run" in sys.argv
    found = missing = 0
    for name in sorted(os.listdir(USAGE)):
        timer_file = os.path.join(TIMER, name)
        if not name.endswith(".json") or not os.path.exists(timer_file):
            continue
        timer = json.load(open(timer_file))
        path = os.path.join(USAGE, name)
        segments = json.load(open(path))
        changed = False
        for segment in segments:
            if not segment["bundleID"].startswith("site:") or segment.get("browserBundleID"):
                continue
            browser = best_browser(segment, timer)
            if browser:
                segment["browserBundleID"] = browser
                found += 1
                changed = True
            else:
                missing += 1
        if changed and not dry_run:
            json.dump(segments, open(path, "w"))
    print(f"{'Would add' if dry_run else 'Added'} the browser to {found} website segments; {missing} without a match.")


if __name__ == "__main__":
    main()
