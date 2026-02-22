# Changelog

All notable changes to Push-Up Tracker are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [1.0.0] — 2026-02-22

### Added
- **Mode A (Standalone)**: full push-up tracking with no phone or internet
  required.
- **Main screen**: circular progress arc, total / goal / remaining, %, today's
  count, 7-day average, pace row for date-goal mode.
- **Quick Add screen**: pre-set +5 / +10 / +20 / +25 buttons, custom counter,
  single-level undo.
- **Custom counter**: dial any count 1–999 with UP/DOWN, confirm with SELECT.
- **Graph screen**: daily bar chart for 7 / 14 / 30-day range (UP/DOWN to
  cycle), best-day and N-day average footer stats.
- **Milestone system**: vibrate + full-screen celebration at every 10%
  boundary; each milestone triggers exactly once per goal lifetime.
- **Glance view**: compact total + % bar in the watch's Glance panel.
- **Settings menu**: goal type (count/date), goal count presets, end-date
  presets, reset tracking, reset all.
- **Persistence**: all state saved via `Application.Storage`; survives app
  restarts, watch reboots, and firmware updates.
- **English + Hebrew** string resources.
- Supports: Fenix 7 Pro, Fenix 7X Pro, Fenix 7S Pro, Epix 2 Pro, FR965,
  Venu 3. Proportional drawing adapts to any round screen size.

### Architecture
- `AppModel` — single source of truth; all views read from it; delegates write
  to it.
- View stack pattern: all secondary screens pushed (BACK always returns up).
- Milestone index monotonically non-decreasing (correct undo behaviour).

### Known Limitations / Future Work
- Mode B (Garmin Health API companion sync) is not yet implemented; see README
  for how to enable it when API credentials are available.
- Single-level undo only.
- No background reminder notifications (CIQ platform limitation).
