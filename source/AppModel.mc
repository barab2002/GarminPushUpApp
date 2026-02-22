// ============================================================
// AppModel.mc - Central data model for Push-Up Tracker
//
// Single source of truth for all app state. All reads/writes
// go through this class. Persisted via Application.Storage.
//
// STORAGE LAYOUT (all keys are short strings to save space):
//   "init"      Boolean  - whether first-run setup has occurred
//   "total"     Number   - total push-ups since startDate
//   "goalCnt"   Number   - goal push-up count (default 10000)
//   "goalType"  String   - "count" or "date"
//   "startDate" String   - "YYYY-MM-DD" tracking start
//   "targDate"  String   - "YYYY-MM-DD" optional target date
//   "lastMs"    Number   - last milestone index triggered (0..10)
//   "daily"     Dict     - "YYYY-MM-DD" -> Number per-day totals
//   "lastAdd"   Number   - amount of last add (for undo)
// ============================================================

import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

class AppModel {

    // ----- Storage keys (short = less storage overhead) -----
    private static const K_INIT     as Lang.String = "init";
    private static const K_TOTAL    as Lang.String = "total";
    private static const K_GOALCNT  as Lang.String = "goalCnt";
    private static const K_GOALTYPE as Lang.String = "goalType";
    private static const K_STARTDT  as Lang.String = "startDate";
    private static const K_TARGDT   as Lang.String = "targDate";
    private static const K_LASTMS   as Lang.String = "lastMs";
    private static const K_DAILY    as Lang.String = "daily";
    private static const K_LASTADD  as Lang.String = "lastAdd";

    // ----- Goal type constants -----
    static const GOAL_COUNT as Lang.String = "count";
    static const GOAL_DATE  as Lang.String = "date";

    // ----- Public in-memory state -----
    var totalPushups    as Lang.Number;   // all-time total since startDate
    var goalCount       as Lang.Number;   // target push-up count
    var goalType        as Lang.String;   // GOAL_COUNT or GOAL_DATE
    var startDate       as Lang.String;   // "YYYY-MM-DD"
    var targetDate      as Lang.String?;  // "YYYY-MM-DD" or null
    var lastMilestone10 as Lang.Number;   // 0=none triggered, 1=10%, …, 10=100%
    var dailyTotals     as Lang.Dictionary; // "YYYY-MM-DD" -> Number
    var lastAddAmount   as Lang.Number;   // last add amount (enables undo)

    // --------------------------------------------------------
    function initialize() as Void {
        _applyDefaults();
    }

    // Apply factory-default values (called on first run or resetAll)
    private function _applyDefaults() as Void {
        totalPushups    = 0;
        goalCount       = 10000;
        goalType        = GOAL_COUNT;
        startDate       = getTodayString();
        targetDate      = null;
        lastMilestone10 = 0;
        dailyTotals     = {};
        lastAddAmount   = 0;
    }

    // =========================================================
    // Persistence
    // =========================================================

    //! Load all state from Application.Storage.
    //! Call once at app start (onStart).
    function load() as Void {
        var init = Application.Storage.getValue(K_INIT);
        if (init == null) {
            // First run – persist defaults so next load works
            save();
            return;
        }
        var v;

        v = Application.Storage.getValue(K_TOTAL);
        if (v instanceof Lang.Number) { totalPushups = v as Lang.Number; }

        v = Application.Storage.getValue(K_GOALCNT);
        if (v instanceof Lang.Number) { goalCount = v as Lang.Number; }

        v = Application.Storage.getValue(K_GOALTYPE);
        if (v instanceof Lang.String) { goalType = v as Lang.String; }

        v = Application.Storage.getValue(K_STARTDT);
        if (v instanceof Lang.String) { startDate = v as Lang.String; }

        v = Application.Storage.getValue(K_TARGDT);
        targetDate = (v instanceof Lang.String) ? (v as Lang.String) : null;

        v = Application.Storage.getValue(K_LASTMS);
        if (v instanceof Lang.Number) { lastMilestone10 = v as Lang.Number; }

        v = Application.Storage.getValue(K_DAILY);
        if (v instanceof Lang.Dictionary) { dailyTotals = v as Lang.Dictionary; }

        v = Application.Storage.getValue(K_LASTADD);
        if (v instanceof Lang.Number) { lastAddAmount = v as Lang.Number; }
    }

    //! Persist all state. Call after any mutation that must survive restart.
    function save() as Void {
        Application.Storage.setValue(K_INIT,     true);
        Application.Storage.setValue(K_TOTAL,    totalPushups);
        Application.Storage.setValue(K_GOALCNT,  goalCount);
        Application.Storage.setValue(K_GOALTYPE, goalType);
        Application.Storage.setValue(K_STARTDT,  startDate);
        if (targetDate != null) {
            Application.Storage.setValue(K_TARGDT, targetDate);
        } else {
            Application.Storage.deleteValue(K_TARGDT);
        }
        Application.Storage.setValue(K_LASTMS,  lastMilestone10);
        Application.Storage.setValue(K_DAILY,   dailyTotals);
        Application.Storage.setValue(K_LASTADD, lastAddAmount);
    }

    // =========================================================
    // Core push-up operations
    // =========================================================

    //! Add push-ups. Updates total + daily map + undo buffer.
    //! Returns the milestone % just crossed (10/20/…/100), or 0 if none.
    //! Caller must show milestone UI if return value > 0.
    function addPushups(count as Lang.Number) as Lang.Number {
        if (count <= 0) { return 0; }

        var oldTotal = totalPushups;
        totalPushups += count;
        lastAddAmount = count;

        // Update today's daily total
        var today = getTodayString();
        var existing = dailyTotals[today];
        if (existing instanceof Lang.Number) {
            dailyTotals[today] = (existing as Lang.Number) + count;
        } else {
            dailyTotals[today] = count;
        }

        // Detect highest newly-crossed milestone (only moves forward)
        var milestone = _findNewMilestone(oldTotal, totalPushups);
        if (milestone > 0) {
            lastMilestone10 = milestone / 10;
        }

        save();
        return milestone;
    }

    //! Undo the last add operation. Returns true if successful.
    //! Note: lastMilestone10 is NOT rolled back on undo (milestones only advance).
    function undoLast() as Lang.Boolean {
        if (lastAddAmount <= 0) { return false; }

        var amount = lastAddAmount;
        totalPushups -= amount;
        if (totalPushups < 0) { totalPushups = 0; }

        var today = getTodayString();
        var existing = dailyTotals[today];
        if (existing instanceof Lang.Number) {
            var newDay = (existing as Lang.Number) - amount;
            if (newDay <= 0) {
                dailyTotals.remove(today);
            } else {
                dailyTotals[today] = newDay;
            }
        }

        lastAddAmount = 0;  // Prevent double-undo
        save();
        return true;
    }

    //! Reset tracking (clear totals, reset start date) but keep goal settings.
    function resetTracking() as Void {
        totalPushups    = 0;
        startDate       = getTodayString();
        lastMilestone10 = 0;
        dailyTotals     = {};
        lastAddAmount   = 0;
        save();
    }

    //! Full reset: restore all defaults including goal settings.
    function resetAll() as Void {
        _applyDefaults();
        Application.Storage.clearValues();
        save();
    }

    // =========================================================
    // Computed stats
    // =========================================================

    //! Today's push-up count.
    function getTodayTotal() as Lang.Number {
        var v = dailyTotals[getTodayString()];
        return (v instanceof Lang.Number) ? (v as Lang.Number) : 0;
    }

    //! Progress percentage 0–100 (integer, capped at 100 for display).
    function getProgressPct() as Lang.Number {
        if (goalCount <= 0) { return 0; }
        var pct = (totalPushups * 100) / goalCount;
        return pct > 100 ? 100 : pct;
    }

    //! Progress as float 0.0–100.0 (for smooth arc drawing).
    function getProgressPctFloat() as Lang.Float {
        if (goalCount <= 0) { return 0.0f; }
        var pct = totalPushups.toFloat() * 100.0f / goalCount.toFloat();
        return pct > 100.0f ? 100.0f : pct;
    }

    //! Average push-ups per day over the last N days (integer, rounded down).
    function getAvgPerDay(days as Lang.Number) as Lang.Number {
        if (days <= 0) { return 0; }
        var sum  = 0;
        var now  = Time.now();
        for (var i = 0; i < days; i++) {
            var m   = new Time.Moment(now.value() - i * 86400);
            var ds  = momentToDateString(m);
            var v   = dailyTotals[ds];
            if (v instanceof Lang.Number) { sum += v as Lang.Number; }
        }
        return sum / days;
    }

    //! Highest single-day count across all recorded days.
    function getBestDay() as Lang.Number {
        var best = 0;
        var vals = dailyTotals.values();
        for (var i = 0; i < vals.size(); i++) {
            var v = vals[i];
            if (v instanceof Lang.Number && (v as Lang.Number) > best) {
                best = v as Lang.Number;
            }
        }
        return best;
    }

    //! Returns an array of daily push-up counts for the last `days` days.
    //! Index 0 = oldest day, index (days-1) = today.
    function getDailyData(days as Lang.Number) as Lang.Array {
        var result = new[days];
        var now    = Time.now();
        for (var i = 0; i < days; i++) {
            var daysBack = days - 1 - i;
            var m  = new Time.Moment(now.value() - daysBack * 86400);
            var ds = momentToDateString(m);
            var v  = dailyTotals[ds];
            result[i] = (v instanceof Lang.Number) ? (v as Lang.Number) : 0;
        }
        return result;
    }

    //! Days remaining until targetDate (0 if past, -1 if no target set).
    function getDaysRemaining() as Lang.Number {
        if (targetDate == null) { return -1; }
        var parsed = parseDateStr(targetDate as Lang.String);
        if (parsed == null) { return -1; }
        var targetMoment = Gregorian.moment({
            :year   => parsed[0],
            :month  => parsed[1],
            :day    => parsed[2],
            :hour   => 23,
            :minute => 59,
            :second => 59
        });
        var diffSec = targetMoment.value() - Time.now().value();
        var days = diffSec / 86400;
        return (days > 0) ? days : 0;
    }

    //! Push-ups/day needed to reach goalCount by targetDate (0 if goal met or no target).
    function getRequiredPace() as Lang.Number {
        if (goalCount <= 0 || targetDate == null) { return 0; }
        var remaining = goalCount - totalPushups;
        if (remaining <= 0) { return 0; }
        var daysLeft = getDaysRemaining();
        if (daysLeft <= 0) { return remaining; }   // show full remaining if overdue
        return (remaining + daysLeft - 1) / daysLeft;  // ceiling division
    }

    //! Current push-ups/day since startDate.
    function getCurrentPace() as Lang.Number {
        var days = getDaysSinceStart();
        if (days <= 0) { return totalPushups; }
        return totalPushups / days;
    }

    //! Elapsed days since startDate (minimum 1 to avoid division by zero).
    function getDaysSinceStart() as Lang.Number {
        var parsed = parseDateStr(startDate);
        if (parsed == null) { return 1; }
        var startMoment = Gregorian.moment({
            :year   => parsed[0],
            :month  => parsed[1],
            :day    => parsed[2],
            :hour   => 0,
            :minute => 0,
            :second => 0
        });
        var diffSec = Time.now().value() - startMoment.value();
        var days = diffSec / 86400;
        return (days > 0) ? days : 1;
    }

    // =========================================================
    // Milestone logic
    // =========================================================

    //! Find the highest milestone % newly crossed going from oldTotal → newTotal.
    //! Boundaries: 10, 20, …, 100.
    //! Returns the % integer (e.g. 50) or 0 if no new milestone.
    //! Updates lastMilestone10 only if caller passes result back via addPushups().
    private function _findNewMilestone(
        oldTotal as Lang.Number,
        newTotal as Lang.Number
    ) as Lang.Number {
        if (goalCount <= 0) { return 0; }
        var boundaries = [10, 20, 30, 40, 50, 60, 70, 80, 90, 100];
        var hit = 0;
        for (var i = 0; i < boundaries.size(); i++) {
            var pct = boundaries[i];
            var idx = pct / 10;              // 1..10
            if (idx <= lastMilestone10) { continue; }  // already triggered
            // Threshold: ceiling(goalCount * pct / 100)
            var threshold = (goalCount * pct + 99) / 100;
            if (newTotal >= threshold) {
                hit = pct;  // keep looping to find the highest
            }
        }
        return hit;
    }

    // =========================================================
    // Date utilities (static helpers)
    // =========================================================

    //! Convert Time.Moment to "YYYY-MM-DD" string.
    static function momentToDateString(m as Time.Moment) as Lang.String {
        var info = Gregorian.info(m, Time.FORMAT_SHORT);
        return Lang.format("$1$-$2$-$3$", [
            info.year,
            info.month.format("%02d"),
            info.day.format("%02d")
        ]);
    }

    //! Return today's date as "YYYY-MM-DD".
    static function getTodayString() as Lang.String {
        return momentToDateString(Time.now());
    }

    //! Parse "YYYY-MM-DD" → [year, month, day] array, or null on failure.
    static function parseDateStr(s as Lang.String) as Lang.Array? {
        if (s == null || s.length() < 10) { return null; }
        var year  = s.substring(0, 4).toNumber();
        var month = s.substring(5, 7).toNumber();
        var day   = s.substring(8, 10).toNumber();
        if (year == null || month == null || day == null) { return null; }
        return [year, month, day];
    }

    //! Get day-of-week abbreviation (2 chars) for a "YYYY-MM-DD" string.
    //! Returns "??" if parsing fails.
    static function getDayAbbrev(dateStr as Lang.String) as Lang.String {
        var parsed = parseDateStr(dateStr);
        if (parsed == null) { return "??"; }
        var m = Gregorian.moment({
            :year => parsed[0], :month => parsed[1], :day => parsed[2],
            :hour => 12, :minute => 0, :second => 0
        });
        var info = Gregorian.info(m, Time.FORMAT_SHORT);
        var days = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"];
        var dow  = info.day_of_week;  // 1=Sun, 2=Mon, …, 7=Sat
        return (dow >= 1 && dow <= 7) ? days[dow - 1] : "??";
    }

    //! Add `offsetDays` to today and return the resulting "YYYY-MM-DD" string.
    static function dateFromToday(offsetDays as Lang.Number) as Lang.String {
        var m = new Time.Moment(Time.now().value() + offsetDays * 86400);
        return momentToDateString(m);
    }

}
