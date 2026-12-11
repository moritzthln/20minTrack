# CLAUDE.md — 20minTrack

macOS menu bar time tracker: the day is a grid of wall-clock-aligned
20-minute blocks. Every 20 minutes the app chimes and asks "Was hast du
gemacht?" — one line of text (optional) plus a label. Missed blocks
(sleep, away) collapse into one pending range settled at the next
check-in; a strip of today's blocks allows manual edits. Daily Fazit,
per-label statistics (Tag/Woche/Monat/Jahr/Aktivität). v2 adds a local frontmost-app recorder
feeding a "Benutzt: Chrome 12 min …" memory-aid line into the check-in
and the slot editor, makes the statistics day strip clickable (backfill
editor for past days, "24:00" end option), and advances the check-in
anchor over manually backfilled blocks so they never re-prompt.
v3 is the no-gap fast flow: "Später" replaced skip (the span stays
pending until labeled — nothing is silently dropped), the last saved
label is preselected (`Preferences.lastLabelID` — Return alone saves),
chips are a toggle selection of up to two labels (two = 10/10 split per
block via `HalfSplit`; a click on a selected chip deselects, it never
saves), ⌘1–⌘9 (and ⌘0 for a 10th label) pick-and-save a single label, and tapping an
empty slot opens the editor over the whole surrounding gap (capped at
the running block today). v4: the popover is wide (540 pt) and every
boundary pops a centered floating check-in window
(`CheckinWindowController`: NSWindow, level .floating, all Spaces +
fullScreenAuxiliary, re-centered on every show, Esc postpones, closes
itself when nothing is pending — `autoOpenPopover` now gates this
window instead of the popover). v5: prompt suppression — while a macOS
Focus mode is active (`FocusAssertions` parses
~/Library/DoNotDisturb/DB/Assertions.json, fail-open; settings toggle
`suppressDuringFocus`) and via the manual popover bell — a timed mute (`mutedUntil` pref:
20 min / 1 h / 2 h / until tomorrow, expires on its own, never silent
forever); since v8 every prompt goes through `PromptPolicy` (see below).
v6: bilingual UI — `L10n.swift` (`loc(de, en)`, `germanUI`,
`l10nLocale`) follows the system language, `TrackLabel.defaults(german:)`
seeds English label names on non-German systems (ids unchanged), the
share package carries a German and an English install guide.
v7: ⌘0 saves the 10th label in the check-in, and a morning Fazit
catch-up — a day that ended without a Fazit prompts once more the next
day from 09:30 (`FazitCatchup.dueDay`; window closes when the evening
prompt takes over, absent days and days without entries never prompt,
same mute/Focus gates, `FazitWindowController.show(catchupFor:)`).
Public on GitHub (moritzthln/20minTrack, PolyForm Noncommercial 1.0.0 — no commercial use): English README.md +
README.de.md, install.sh one-liner (latest release ZIP), CI (tests +
universal build). README screenshots: **after every visible UI change run
`./Scripts/render_screenshots.sh`** (after `./build.sh`) and commit
docs/images/ with the change — the user wants them always current. It
backs up the real defaults + data dir, writes demo data
(`Scripts/demo_data.py`), renders check-in, popover, stats tabs and
settings off-screen via `SnapshotMode` (`TWENTYMINTRACK_SNAPSHOT=<dir>`),
strips PNG metadata and always restores the real data (trap on exit).
Releases: `./release.sh X.Y.Z` (semver; needs entries under CHANGELOG [Unreleased]; bumps Info.plist, tags, publishes ZIP + .sha256). Every user-visible change gets a CHANGELOG [Unreleased] line.
v8 (user request 2026-12-03, "less forced"): `PromptPolicy` is the single
prompt gate (rhythm 20/40/60/120 min counted from the last prompt, skip
while away = 5 min no input, active hours with midnight wrap), driven by
`StatusBarController.promptIfDue` from boundaries and the 10 s tick;
`CheckinSpan` + the check-in's "+1 h / +2 h" log ahead past the pending
end. Statistics → Aktivität (`StatsActivityView`, `ActivityStripView`,
`ActivityMath`) shows recorded app/site segments; the Timer's activity
was imported via `Scripts/import_from_timer.py` (missing days only).
v9 (2026-12-03): pauses expire (`Preferences.pausedUntil`, max one week,
legacy `trackingPaused` flag ignored; `StatusBarController` posts
`trackerSettingsChanged` when a pause expires); `LabelSuggestion` learns
app → label from the last 21 days (per day, cached daily in
`TrackerViewModel`) and preselects in the check-in with a "because of"
hint (`suggestFromActivity`, default on); `WeekReview.dueWeek` + 
`WeekReviewView` (Sunday at the evening time replaces the daily prompt;
Monday replaces the Fazit catch-up; stored as `weekReview` in the
Monday's day file). Days always use the Mac's current time zone (user
2026-12-03: "a day is where I am") — per-day zones were removed again.
Voice input for the Fazit was dropped on purpose (Wispr Flow covers it).
v10 (2026-12-03): Activity tab at Timer parity minus the focus filter —
`ActivityRows` (apps / promoted sites merged across browsers incl.
subdomains / browser rows = own time + other sites, `domains` disclosure,
`unknownBrowserID` for sites without browser), `TimelineWindow` zoom/pan
shared by day and week strips, row selection dims the rest, 7-day
sparklines (`ActivityRowView`). `AppUsageSegment.browserBundleID` is
recorded for sites; older data enriched via
`Scripts/enrich_browsers_from_timer.py`. Settings → Aktivität edits
`Preferences.activitySites`. Moritz pauses the Timer's own activity
recording (Timer → Settings → Aktivität) — 20minTrack is the one recorder.
Sibling of `~/AI/Tools/focus-timer-mac` — same house style.

## Tech stack (do NOT apply the workspace default stack here)

- Swift (5.10+; machine has Xcode 27.2 with Swift 6.4 since 2026-12-11),
  SwiftUI views inside an AppKit shell (NSStatusItem + NSPopover +
  NSWindow), menu-bar-only (`LSUIElement`)
- Swift Package Manager only — **no Xcode project**; built via `build.sh`
- Tests run through a custom runner executable (kept deliberately even
  though XCTest is available now — same harness as the Timer app).
- No backend, no network. Persistence: UserDefaults (domain
  `com.moritzthelen.twentymintrack`) + one JSON file per day under
  `~/Library/Application Support/20minTrack/days/` (entries + Fazit) and
  `…/20minTrack/usage/` (app usage segments)

## Commands

**One toolchain standard: Xcode.** SwiftUI on the macOS 27 SDK needs a
compiler plugin that only Xcode ships; the Command Line Tools 27 cannot
build the app. `build.sh` + `test.sh` switch to `/Applications/Xcode.app`
when the Command Line Tools are selected (keep that block identical in
both). Never work around a toolchain problem by building against an
older SDK.

- Test: `./test.sh`  (custom runner — NOT `swift test`)
- Each arch slice builds in its own scratch path (`.build/slice-<arch>`):
  a shared `.build` makes SwiftPM reuse the other triple's build
  description and fail with "command … not registered".
- `NO_INSTALL=1 ./build.sh` builds `dist/` only (CI); both scripts honor
  a preset `DEVELOPER_DIR`.
- Product paths come from `swift build … --show-bin-path`, never
  hardcoded: Swift 6.4 moved them (`out/Products/Release`).
- Build + install release app: `./build.sh` → `/Applications/20minTrack.app`
- Share package: `./package.sh` → `dist/20minTrack.zip`
- After switching toolchains: `rm -rf .build` — mixed toolchain
  artifacts break the link (missing coro stub symbols).

## Architecture

- `Sources/TwentyCore/` — library target, all testable logic:
  - `SlotGrid` — wall-clock 20-min grid math (floor/next/boundaries/
    blockCount), Calendar-based, DST-safe
  - `CheckinRules` — `pendingRange(anchor:now:)`: anchor → last completed
    boundary, lookback capped at start of yesterday
  - `Entry` + `DayStore` — per-day JSON; `insert` splits at midnight and
    trims overlapped entries (last write wins — powers editing), Fazit
    get/set, corrupt file reads as empty day
  - `GapFill` — interval subtraction; check-ins fill only untracked gaps
    so manual strip edits survive
  - `TrackLabel` + `Preferences` — eight seeded labels (stable slug ids:
    focus-mma, half-focus, orga, calls, no-focus, fun, sport, sleep), add/update/archive
    (archived = hidden from pickers, still resolvable), checkinAnchor,
    chimeVolume, autoOpenPopover, trackingPaused
  - `StatsMath` — per-label totals, untracked seconds, "39 %" share
    labels, ISO week days (Monday start, locale-independent)
  - `DayAttribution` — settled days (older than yesterday, i.e. past the
    check-in lookback) count their remaining gaps as Ablenkung
    ("deliberately untracked"); today/yesterday stay "Nicht erfasst",
    and a day without a single entry is never attributed (pre-install /
    Mac-off days would otherwise become 24 h of distraction). Used by
    all four stats tabs.
  - `Absence` + `AbsenceRules` — planned away periods (whole days,
    inclusive; stored in Preferences.absences): absent days never
    prompt (check-in + Fazit), never count gaps as Ablenkung, and
    `normalizedAnchor` walks the anchor to the first midnight after
    chained absences so the return check-in skips them
  - `FazitCatchup` — morning catch-up window rule for a missed Fazit
  - `TimeFormatting` ("1 h 25 min", "09:05") · `MenuBarPresentation`
    (paused → pause icon; pending → filled symbol + block count; else
    "n m" to next boundary)
  - v2: `AppUsageSegment`/`AppUsageTotal` + `AppUsageStore` (per-day
    JSON, heartbeat `upsert` insert-or-replace by id with midnight
    split, `totals(in:)` for two-adjacent-day ranges) + `AppUsageMath`
    (clipped per-bundle aggregation, latest name wins) ·
    `AnchorAdvance` (anchor walks over fully covered blocks — backfilled
    time counts as settled; used in `TrackerViewModel.normalizeAnchor`
    together with the future-anchor clamp)
- `Sources/TwentyTrackApp/` — executable (bundle: `20minTrack.app`):
  - `main.swift` — accessory policy, duplicate-instance guard, ⌘Q menu
  - `StatusBarController` — status item + popover owner; boundary →
    reload, chime, check-in window via `promptIfDue` (`PromptPolicy`, rhythm counted from `lastPromptAt`);
    10 s title refresh; 2 s post-launch pending check (login case);
    fresh NSHostingController per popover open (state reset)
  - `BoundaryScheduler` — one timer to the next boundary + wake/clock
    observers (no catch-up storm — pending absorbs missed boundaries)
  - `SoundPlayer` (single Glass chime) · `LaunchAtLogin` (SMAppService,
    no LaunchAgent fallback) · `MainWindowController` (one window,
    toolbar tabs Statistik | Einstellungen, title follows the tab)
  - v2 `AppUsageTracker` — frontmost-app recorder: didActivate opens/
    closes segments, sleep/lock close, wake/unlock reopen, 60 s
    heartbeat upsert, `flush()` before usage reads, own app never
    recorded, `trackingPaused` pauses it. Input-idle: after 5 min
    without input (`IdleClock`) the open segment ends where input
    stopped and reopens on the next input
  - `Views/` — `TrackerViewModel` (all writes go through it; check-in
    saves fill gaps then advance the anchor; strip edits never move the
    anchor), `PopoverRootView` (checkin/idle/edit/fazit modes + today
    strip + footer), `CheckinView`, `IdleView`, `SlotEditView`,
    `FazitView`, `DayStripView` (Canvas, tap → slot), `LabelChipsView`,
    `LabelPalette`, `PillButtonStyle`, `StatsView` + `StatsDayView` +
    `StatsWeekView` + `LabelTotalsList`, `SettingsView`
- `Tests/TwentyTrackTestRunner/` — custom harness + suites

## Conventions

- UI strings German, code/comments/commits English
- Personal tool UX: design the one-interaction path first (preselect the last value, Enter/one click, free text optional); no automation that guesses or fills in data (offer it only as a switchable suggestion); no silent data loss ("Later" instead of "Skip"). "An app like X" means X's platform and build style.
- Specs: `docs/superpowers/specs/2026-08-09-20mintrack-design.md` (v1),
  `docs/superpowers/specs/2026-08-09-20mintrack-v2-design.md` (v2)
- Plan: `docs/superpowers/plans/2026-08-09-20mintrack-implementation.md`
  (v1; v2 executed spec-direct)
- Hard limits: files ≤ 800 lines, functions ≤ 80 lines
- Non-goals v1 (do not add unasked): Notification Center, bundled
  sounds, export, month view, goals/streaks/heatmaps, sync, hotkeys,
  floating window, auto-prompted Fazit
- Non-goals v2: automatic sleep window / auto-fill (explicitly rejected
  by the user), browser-tab domains,
  usage statistics views, multi-day spans in one editor save
