<div align="center">

<img src="docs/images/icon.png" width="128" alt="20minTrack app icon">

# 20minTrack

**Know where your day actually went — in 20-minute blocks.**

A tiny macOS menu bar app that asks *"What did you do?"* every 20 minutes.
One keystroke to answer, nothing ever slips through the cracks, and honest statistics at the end of the week.

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white)](#install)
[![Universal](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-555555)](#install)
[![Swift](https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white)](Package.swift)
[![License: PolyForm Noncommercial](https://img.shields.io/badge/license-PolyForm%20Noncommercial-blue)](LICENSE)

[**Install**](#install) · [Why](#how-is-this-different) · [Features](#features) · [How it works](#how-it-works) · [Privacy](#privacy) · [Contributing](#contributing) · [Deutsch](README.de.md)

<br>

<img src="docs/images/checkin.png" width="620" alt="The check-in window: pick a label, add an optional note, press Return">

</div>

---

## Why

Timers measure what you *planned*. 20minTrack records what you *did*.

Every 20 minutes, on the clock (:00, :20, :40), a small window pops up in the middle of your screen. You pick a label — *Focus Work*, *Calls*, *Distraction*, … — optionally type a few words, and press <kbd>Return</kbd>. That's it. Two seconds, then back to work.

The result is a complete, block-by-block picture of your day: how much real focus you got, where the afternoon disappeared, and whether you're hitting the goals you set yourself.

## How is this different?

There are three common ways to track time on a Mac — and each one leaves a hole:

- **Start/stop timers** (Toggl, Clockify, …) only work if you remember to press *start* — and *stop*. The hours you forget are exactly the ones you'd want to know about.
- **Automatic trackers** (Timing, RescueTime, Rize, …) record which app was open, not what you were doing. Two hours in Chrome can be deep research or YouTube. They also cost $100+ per year.
- **Interval prompters** (Daily, TagTime) ask you periodically — the right idea. Daily is a paid subscription; TagTime samples at random moments, which estimates your week well but never gives you a complete day.

20minTrack takes the interval idea and makes it complete:

| | Start/stop timers | Automatic trackers | 20minTrack |
|---|:---:|:---:|:---:|
| Works without remembering to start | ➖ | ✅ | ✅ |
| Knows *what* you did, not just which app was open | ✅ | ➖ | ✅ |
| Forgotten time comes back to you instead of vanishing | ➖ | ➖ | ✅ |
| Every minute of the day accounted for | ➖ | ➖ | ✅ |
| Rates the *quality* of work (focus / half focus / distraction) | ➖ | guessed from the app | ✅ you decide |
| Free, source code public | some | ➖ | ✅ |
| 100 % local, no account | some | some | ✅ |

What only 20minTrack does, as far as we know:

- **Nothing ever gets lost.** Missed blocks don't disappear — they wait as one pending range until you've labeled them. Your Mac was asleep for the night? One click: *Sleep*.
- **The clock is the grid.** Blocks start at :00, :20 and :40, so every day has the same 72 slots — days and weeks stay directly comparable.
- **Two-second answers.** Last label preselected, <kbd>Return</kbd> saves, <kbd>⌘1</kbd>–<kbd>⌘0</kbd> for everything else. Fast enough that you'll actually keep doing it.
- **Automatic data as a hint, not a verdict.** The check-in shows which apps and sites you used in the block, so you remember — but *you* decide what it was.
- **Honesty built in.** Leave a day blank and it counts as distraction once it's settled. You can't hide from your own statistics.

### Who it's for

- **Freelancers and founders** who want to know where the week really went — not just billable hours.
- **Anyone working on deep focus** who wants a number for it: hours of real focus per day, and the ratio to half-focus and distraction.
- **People with ADHD or "time blindness"** — a gentle check-in every 20 minutes is an anchor, and the strip of colored blocks makes the day visible.
- **Students** who want an honest picture of study time instead of a guess.

## Features

<table>
<tr>
<td width="50%" valign="top">

### ⚡️ One-keystroke check-ins
Your last label is preselected — <kbd>Return</kbd> saves. <kbd>⌘1</kbd>–<kbd>⌘9</kbd> (and <kbd>⌘0</kbd>) pick a label and save instantly. Pick **two** labels and the block is split 10/10.

### 🧩 No gaps, ever
Mac asleep? In a meeting? Missed blocks collapse into **one pending range** that's asked about next time. Split it with *From / until*, fill it piece by piece — the window stays until everything is covered. *Later* postpones, but never drops time.

### 🧠 A memory aid built in
"Used during this time: Xcode 21 min · github.com 9 min" — the apps (and browser sites) you used in the block are listed right in the check-in, optionally next to your calendar events, so you never have to guess.

</td>
<td width="50%" valign="top">

### 📊 Statistics that tell the truth
Day, week, month and year views with focus time, focus ratio, distraction, per-label bars and clickable day strips to edit the past. Settled days count untracked time as distraction — no hiding.

### 🎯 Daily goals
Set a goal per label (*4 h 30 min focus*, *8 h sleep*) and watch progress bars fill up — per day, and scaled to the week.

### 🌙 Daily review
An evening reminder for a short *Fazit* of the day. Missed it? You're asked once more the next morning.

### 🔕 Respectful — and as relaxed as you want
Silent during macOS Focus modes, timed mute for calls, planned absences for vacations. Not a fan of every 20 minutes? Let it ask every 40 min, 1 h or 2 h, skip asking while you're away from the Mac, limit it to your working hours, or log *"the next 2 h"* in one go. The grid stays 20 minutes, and nothing is ever filled in for you.

### 🧭 Smart, never pushy
The check-in preselects the label you usually pick for the apps you just used — one Return and you're done. A pause always ends on its own (one week at most), and on Sunday evening a short weekly review puts the week next to the one before.

### 📈 Activity
A separate tab shows what actually ran on your Mac — apps and websites on a zoomable timeline, right under what you logged, per day or week. Click an app to highlight it, see its last seven days at a glance, fold out each browser's websites, and pin the sites you care about (YouTube, Instagram, …) as their own rows.

</td>
</tr>
</table>

<table>
<tr>
<td width="50%"><img src="docs/images/stats-week.png" alt="Weekly statistics with goals, trend chart and day strips"></td>
<td width="50%"><img src="docs/images/stats-day.png" alt="Daily statistics with goals, time strip and entry list"></td>
</tr>
<tr>
<td align="center"><sub><b>Week</b> — goals, trend per label, every block of every day</sub></td>
<td align="center"><sub><b>Day</b> — totals, goals, timeline and merged entries</sub></td>
</tr>
<tr>
<td width="50%"><img src="docs/images/stats-activity.png" alt="Activity tab: apps and websites per day on a timeline, with time and share"></td>
<td width="50%"><img src="docs/images/checkin.png" alt="Check-in window with +1 h / +2 h to log ahead"></td>
</tr>
<tr>
<td align="center"><sub><b>Activity</b> — what ran on the Mac, day or week</sub></td>
<td align="center"><sub><b>Check-in</b> — one keystroke, or log the next 1–2 h ahead</sub></td>
</tr>
<tr>
<td width="50%"><img src="docs/images/popover.png" alt="Menu bar popover with check-in, today's strip and daily notes"></td>
<td width="50%"><img src="docs/images/settings.png" alt="Settings with labels, daily goals and absences"></td>
</tr>
<tr>
<td align="center"><sub><b>Menu bar popover</b> — check-in, today's strip, live notes</sub></td>
<td align="center"><sub><b>Settings</b> — your own labels, colors and daily goals</sub></td>
</tr>
</table>

## Install

**Requirements:** macOS 13 Ventura or newer · Apple Silicon or Intel

### Option 1 — one line in Terminal (recommended)

```bash
curl -fsSL https://raw.githubusercontent.com/moritzthln/20minTrack/main/install.sh | bash
```

Downloads the latest release, installs it to `/Applications`, and starts it. A small circle with a countdown appears in your menu bar.

### Option 2 — manual download

1. Download **`20minTrack.zip`** from the [latest release](https://github.com/moritzthln/20minTrack/releases/latest).
2. Unzip it and drag **20minTrack.app** into your *Applications* folder.
3. The app isn't notarized by Apple, so macOS blocks the first launch. Run this once in Terminal:
   ```bash
   xattr -cr /Applications/20minTrack.app
   ```
4. Open the app.

> **Tip:** Click the menu bar circle → **⋯** → **Settings** → enable **Launch at login**.

### Option 3 — build from source

```bash
git clone https://github.com/moritzthln/20minTrack.git
cd 20minTrack
./build.sh        # universal release build, installed to /Applications
```

Needs Xcode (free on the App Store). On macOS 26 and older the Command Line Tools (`xcode-select --install`) are enough.

## How it works

```mermaid
flowchart LR
    A["⏰ :00 · :20 · :40<br/>block ends"] --> B{"Anything<br/>pending?"}
    B -- "Focus mode / muted /<br/>absent day" --> S["🔕 stay silent<br/>(time stays pending)"]
    B -- yes --> C["🪟 Check-in window<br/>center of the screen"]
    C -- "Return / ⌘1–⌘0" --> D["✅ Saved<br/>block covered"]
    C -- "Later" --> P["⏳ Stays pending<br/>asked again next block"]
    S --> P
    P --> B
```

- **The day is a grid** of wall-clock-aligned 20-minute blocks — 72 per day.
- **Nothing is dropped.** Unanswered blocks stay pending and merge into one range. Lookback reaches back to the start of yesterday, so a forgotten evening can always be filled in the next morning.
- **Editing is easy.** Click any block in a day strip (popover or statistics) to edit it; click an empty one and the editor opens over the whole surrounding gap — drag across a strip to select a range.
- **Older days settle.** Anything still untracked from the day before yesterday counts as *Distraction* in the statistics ("deliberately untracked"). Days without a single entry and planned absences never do.

### Keyboard shortcuts (check-in)

| Key | Action |
|---|---|
| <kbd>Return</kbd> | Save with the selected label(s) |
| <kbd>⌘1</kbd> … <kbd>⌘9</kbd>, <kbd>⌘0</kbd> | Pick label 1–10 and save immediately |
| <kbd>Esc</kbd> | Later — keep the range pending |
| Click a selected label | Deselect it (never saves) |

Labels, colors and goals are fully customizable in Settings. The app speaks **English and German** (follows the system language, switchable in Settings).

## Privacy

Everything stays on your Mac. No account, no cloud, no analytics, no network requests.

| What | Where |
|---|---|
| Entries and daily reviews | `~/Library/Application Support/20minTrack/days/YYYY-MM-DD.json` |
| App usage (memory aid) | `~/Library/Application Support/20minTrack/usage/YYYY-MM-DD.json` |
| Settings | `~/Library/Preferences/com.moritzthelen.twentymintrack.plist` |

**Calendar hints are optional** (Settings → Calendar): with your permission, events overlapping a block are shown in the check-in as a reminder. Read-only, nothing leaves your Mac, and events never become entries on their own.

The usage list records which app is frontmost; after 5 minutes without keyboard or mouse input nothing counts. Coming from the [Timer](https://github.com/moritzthln/focus-timer-mac) app? `python3 Scripts/import_from_timer.py` copies its recorded activity over (only for days 20minTrack has none of its own). For Safari, Chrome and Arc it can also show the website domain — macOS asks once per browser for permission, and you can simply decline. The data files are plain JSON, so they're easy to back up, sync yourself, or analyze.

<details>
<summary><b>Uninstall</b></summary>

Quit the app (menu bar circle → right-click → Quit), then:

```bash
rm -rf /Applications/20minTrack.app
rm -rf ~/Library/Application\ Support/20minTrack      # your data — optional
defaults delete com.moritzthelen.twentymintrack        # settings — optional
```
</details>

## FAQ

<details>
<summary><b>"20minTrack can't be opened because Apple cannot check it for malicious software."</b></summary>

The app is ad-hoc signed but not notarized (that needs a paid Apple developer account). Run `xattr -cr /Applications/20minTrack.app` once — the installer script does this for you. Alternatively: *System Settings → Privacy & Security → Open Anyway*.
</details>

<details>
<summary><b>Why does ⌘Q not quit the app?</b></summary>

On purpose: a reflexive ⌘Q would silently stop tracking. Quit via right-click on the menu bar circle → *Quit 20minTrack*.
</details>

<details>
<summary><b>I don't see the menu bar icon.</b></summary>

On MacBooks with a notch, a full menu bar can hide icons behind it. Remove a few other menu bar items, or use a menu bar manager.
</details>

<details>
<summary><b>Can I use it with my own categories?</b></summary>

Yes. Rename, recolor, archive or add labels in Settings. Archived labels disappear from the check-in but old entries keep their name and color.
</details>

## Development

Native Swift + SwiftUI in an AppKit shell (`NSStatusItem`, `NSPopover`, `NSWindow`), Swift Package Manager only — no Xcode project.

```bash
./test.sh       # test suite (custom runner, no XCTest needed)
./build.sh      # universal build + install to /Applications
./package.sh    # shareable dist/20minTrack.zip
./release.sh 1.2.0   # maintainers: version bump, tag, GitHub release
```

Changes per version: [CHANGELOG.md](CHANGELOG.md).

| Path | Contents |
|---|---|
| `Sources/TwentyCore/` | All logic, fully tested: slot grid math, pending ranges, gap filling, attribution, absences, statistics |
| `Sources/TwentyTrackApp/` | The app: status item, windows, SwiftUI views |
| `Tests/TwentyTrackTestRunner/` | Test suites |

Both scripts pin the Command Line Tools toolchain on purpose — see [`CLAUDE.md`](CLAUDE.md) for architecture notes and the reasoning behind it.

## Contributing

Contributions are welcome — bug reports, ideas, translations and pull requests. Please read [**CONTRIBUTING.md**](CONTRIBUTING.md) for the setup, workflow and code style. Found a security problem? See [SECURITY.md](SECURITY.md).

## License

[PolyForm Noncommercial 1.0.0](LICENSE) © Moritz Thelen

Free for personal use, learning, research, and for schools, charities and other noncommercial organizations — use it, modify it, share it. **Commercial use is not permitted** (for example selling the app or a modified version, bundling it into a paid product, or rolling it out inside a company). For a commercial license, [open an issue](https://github.com/moritzthln/20minTrack/issues).
