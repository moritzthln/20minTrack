# Changelog

All notable changes to 20minTrack are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.5.4] - 2026-12-03

### Fixed
- Websites lost their browser when saved, so live-recorded website time showed up without one. Now the browser is stored.
- Guessing a missing browser only borrows one that was in front within 10 minutes.
- The weekly review no longer overwrites a daily review typed in the popover meanwhile, and saves it to the right day after midnight.
- App time cut back for inactivity right before midnight no longer leaves a few phantom minutes on the next day.
- Smoother check-in, weekly review and Activity tab (zoom, drag): data is loaded once instead of on every redraw; the label history is built in the background.

## [1.5.3] - 2026-12-03

### Fixed
- Week chart axis no longer repeats labels like "1 h, 1 h" for small values.

### Changed
- A day is always the 24 hours where you are now: all days are shown in the Mac's current time zone again. The per-day time zones and the "Time zone" setting from 1.4.0 are removed.

## [1.5.2] - 2026-12-03

### Fixed
- Websites recorded without their browser are now counted under the browser that was in front closest in time, instead of an "unassigned" row.
- The window title now really follows the selected tab (Statistik / Einstellungen).

## [1.5.1] - 2026-12-03

### Fixed
- The Statistics/Settings window was titled "Untitled"; it now shows the selected tab.

## [1.5.0] - 2026-12-03

### Added
- Activity tab, like the Timer app: zoom the timeline (pinch, double-click or magnifier; drag to pan, also in the week), click a row to highlight it on the timeline, 7-day sparkline per row.
- Browsers as their own rows that fold out their websites; chosen websites (default instagram.com, youtube.com — Settings → Activity) as separate rows, summed across browsers and subdomains.
- Website time now remembers its browser. `Scripts/enrich_browsers_from_timer.py` adds it to older data from the Timer app's records.

## [1.4.0] - 2026-12-03

### Added
- Label suggestion from activity: the check-in preselects the label you usually pick for the apps you used ("Suggested because of Xcode"). Learned locally from the last three weeks; nothing is saved until you press Return; can be turned off.
- Weekly review on Sunday evening (missed: Monday): the week next to the week before, your daily reviews and a field for the week's review — also editable in Statistics → Week.
- Days remember the time zone they were recorded in, so statistics stay right while traveling. Settings → Time zone chooses the zone for older days.

### Changed
- Pausing always ends: 1 hour, until tomorrow or 1 week at most, then tracking resumes on its own. An old open-ended pause ends with this update.

## [1.3.0] - 2026-12-03

### Added
- Relaxed check-ins (Settings → Check-in rhythm): ask every 20 min, 40 min, 1 h or 2 h; optionally not while you're away from the Mac (one question for the whole time on return); optionally only within your working hours. Defaults stay as before.
- "+1 h / +2 h" in the check-in: save and log that label ahead, so you're not asked during that time.
- Activity tab in Statistics: apps and websites on a day timeline under what you logged, or as a week, with time and share per app.
- `Scripts/import_from_timer.py`: imports activity recorded by the Timer app for days 20minTrack has none of its own.

### Changed
- App time stops counting after 5 minutes without keyboard or mouse input (before, an app left in front counted until the screen locked).

## [1.2.1] - 2026-10-02

### Removed
- The ⌘I / ⌘, shortcuts in the menu bar popover — they didn't fire reliably there. ⌘, still works inside the Statistics/Settings window.

## [1.2.0] - 2026-10-02

### Added
- Week chart "All labels" (now the default): one stacked bar per day showing how it was composed, with exact durations on hover. Picking a single label still shows its bars and goal line. ([#2](https://github.com/moritzthln/20minTrack/issues/2))
- Statistics and Settings share one window with toolbar tabs — closing it never leaves a stray window behind. ([#3](https://github.com/moritzthln/20minTrack/issues/3))
- Calendar hints (opt-in, Settings → Calendar): events that overlap a block appear in the check-in and the block editor as a reminder — read-only, local, never turned into entries. Choose which calendars to use. ([#4](https://github.com/moritzthln/20minTrack/issues/4))
- Shortcuts: ⌘, opens Settings, ⌘I opens Statistics (popover, status item menu, app menu). Pausing deliberately has no shortcut, like Quit.

### Changed
- Notes fields use a soft surface that follows light/dark mode instead of a solid black box. ([#1](https://github.com/moritzthln/20minTrack/issues/1))
- Day strips: the hover time label is centered on the slot and never clipped, the hovered slot is highlighted, and the current-time line stands out on every color. ([#1](https://github.com/moritzthln/20minTrack/issues/1))

## [1.1.1] - 2026-10-01

### Changed
- Licensed under [PolyForm Noncommercial 1.0.0](LICENSE): free for personal and noncommercial use, commercial use not permitted.
- The download ZIP now includes the license text.

## 1.1.0 - 2026-10-01

### Added
- App version shown at the bottom of Settings (helps with bug reports).
- Release script (`release.sh`) and a SHA-256 checksum next to each release ZIP.

## 1.0.0 - 2026-10-01

First public release.

### Added
- 20-minute check-ins on the wall clock with a centered floating window.
- One-keystroke saving: preselected last label, ⌘1–⌘9 and ⌘0.
- Two labels per block (10/10 split), optional notes, last-note reuse.
- Pending ranges: nothing is ever dropped; From/until to fill piece by piece.
- App and browser-site usage as a memory aid in the check-in.
- Statistics: day, week, month, year — focus ratio, distraction, goals, trends.
- Daily goals per label, daily review with evening reminder and morning catch-up.
- Silence during macOS Focus, timed mute, planned absences.
- English and German UI.
- Universal binary (Apple Silicon + Intel), macOS 13+.

[Unreleased]: https://github.com/moritzthln/20minTrack/compare/v1.5.4...HEAD
[1.5.4]: https://github.com/moritzthln/20minTrack/compare/v1.5.3...v1.5.4
[1.5.3]: https://github.com/moritzthln/20minTrack/compare/v1.5.2...v1.5.3
[1.5.2]: https://github.com/moritzthln/20minTrack/compare/v1.5.1...v1.5.2
[1.5.1]: https://github.com/moritzthln/20minTrack/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/moritzthln/20minTrack/compare/v1.4.0...v1.5.0
[1.4.0]: https://github.com/moritzthln/20minTrack/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/moritzthln/20minTrack/compare/v1.2.1...v1.3.0
[1.2.1]: https://github.com/moritzthln/20minTrack/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/moritzthln/20minTrack/compare/v1.1.1...v1.2.0
[1.1.1]: https://github.com/moritzthln/20minTrack/releases/tag/v1.1.1
