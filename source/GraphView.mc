// ============================================================
// GraphView.mc - Push-up progress bar graph
//
// Displays a bar chart of daily push-up counts.
// Three selectable ranges: 7 / 14 / 30 days.
//
// Layout (260×260 Fenix 7 Pro):
//   Top ~45px : title + range label
//   Middle    : bar chart (fills remaining space minus footer)
//   Bottom ~45px: stats (Best day / N-day avg)
//
// Controls:
//   UP   → shorter range (30→14→7)
//   DOWN → longer range  (7→14→30)
//   BACK → return to Main
//
// Drawing algorithm:
//   1. Pull dailyData array from model (oldest→newest)
//   2. Find maxVal; scale bar heights proportionally
//   3. Draw grey background bars + coloured value bars
//   4. Draw X-axis labels (abbreviated DOW for 7d, "15" day-of-month for 14/30d)
//   5. Draw Y-axis with top and midpoint labels
//   6. Highlight today (rightmost bar) in a brighter shade
// ============================================================

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

class GraphView extends WatchUi.View {

    private var _model    as AppModel;
    var dateRange as Lang.Number = 7;   // 7 / 14 / 30; delegate changes this

    // ── Layout constants ─────────────────────────────────────
    private static const MARGIN_LEFT   = 36;
    private static const MARGIN_RIGHT  = 8;
    private static const MARGIN_TOP    = 46;
    private static const MARGIN_BOTTOM = 46;

    // ── Colors ────────────────────────────────────────────────
    private static const C_BG       = Graphics.COLOR_BLACK;
    private static const C_BAR      = Graphics.COLOR_BLUE;
    private static const C_TODAY    = Graphics.COLOR_GREEN;
    private static const C_ZERO_BAR = Graphics.COLOR_DK_GRAY;
    private static const C_AXIS     = Graphics.COLOR_DK_GRAY;
    private static const C_LABEL    = Graphics.COLOR_LT_GRAY;
    private static const C_WHITE    = Graphics.COLOR_WHITE;
    private static const C_ORANGE   = Graphics.COLOR_ORANGE;
    private static const C_TRANS    = Graphics.COLOR_TRANSPARENT;

    function initialize(model as AppModel) {
        View.initialize();
        _model = model;
    }

    function onLayout(dc as Graphics.Dc) as Void { }

    function onShow() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;

        dc.setColor(C_BG, C_BG);
        dc.clear();

        // ── Title ─────────────────────────────────────────────
        dc.setColor(C_LABEL, C_TRANS);
        dc.drawText(cx, 6, Graphics.FONT_XTINY, "DAILY PUSH-UPS",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Range indicator (tap UP/DOWN to change) ───────────
        var rangePrev = _prevRange(dateRange);
        var rangeNext = _nextRange(dateRange);
        var rangeStr  = dateRange.toString() + " days";
        dc.setColor(C_WHITE, C_TRANS);
        dc.drawText(cx, 20, Graphics.FONT_TINY, rangeStr, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(C_AXIS, C_TRANS);
        dc.drawText(cx - 50, 20, Graphics.FONT_XTINY, "▲ " + rangePrev.toString() + "d",
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx + 50, 20, Graphics.FONT_XTINY, rangeNext.toString() + "d ▼",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Compute chart geometry ────────────────────────────
        var chartX = MARGIN_LEFT;
        var chartY = MARGIN_TOP;
        var chartW = w - MARGIN_LEFT - MARGIN_RIGHT;
        var chartH = h - MARGIN_TOP - MARGIN_BOTTOM;

        // Fetch data
        var data   = _model.getDailyData(dateRange);
        var maxVal = _maxOf(data);
        if (maxVal < 1) { maxVal = 1; }  // prevent division by zero

        // ── Axes ─────────────────────────────────────────────
        dc.setColor(C_AXIS, C_TRANS);
        dc.setPenWidth(1);
        // Y axis
        dc.drawLine(chartX, chartY, chartX, chartY + chartH);
        // X axis
        dc.drawLine(chartX, chartY + chartH, chartX + chartW, chartY + chartH);

        // ── Y-axis labels ─────────────────────────────────────
        dc.setColor(C_LABEL, C_TRANS);
        dc.drawText(chartX - 2, chartY - 4, Graphics.FONT_XTINY, maxVal.toString(),
                    Graphics.TEXT_JUSTIFY_RIGHT);
        dc.drawText(chartX - 2, chartY + chartH / 2 - 6, Graphics.FONT_XTINY,
                    (maxVal / 2).toString(), Graphics.TEXT_JUSTIFY_RIGHT);

        // ── Bars ─────────────────────────────────────────────
        var barW      = chartW / dateRange;
        if (barW < 1) { barW = 1; }
        var barGap    = (barW > 4) ? 1 : 0;  // 1px gap if bars are wide enough
        var now       = Time.now();

        // Decide how many X-labels to show (avoid crowding)
        // For 7d: show all; for 14d: every 2nd; for 30d: every 5th
        var labelEvery = 1;
        if (dateRange == 14) { labelEvery = 2; }
        else if (dateRange == 30) { labelEvery = 5; }

        for (var i = 0; i < dateRange; i++) {
            var val      = data[i] as Lang.Number;
            var isToday  = (i == dateRange - 1);
            var x        = chartX + i * barW;

            // Background slot (always shows, even for zero)
            dc.setColor(C_ZERO_BAR, C_TRANS);
            dc.fillRectangle(x + barGap, chartY, barW - barGap, chartH);

            // Value bar
            if (val > 0) {
                var barH2 = (val * chartH) / maxVal;
                if (barH2 < 2) { barH2 = 2; }
                var barY2 = chartY + chartH - barH2;
                dc.setColor(isToday ? C_TODAY : C_BAR, C_TRANS);
                dc.fillRectangle(x + barGap, barY2, barW - barGap, barH2);
            }

            // X-axis label (day-of-week or day-of-month)
            if (i % labelEvery == 0 || isToday) {
                var daysBack  = dateRange - 1 - i;
                var m         = new Time.Moment(now.value() - daysBack * 86400);
                var xLabel    = _xLabel(m, dateRange);
                var xLabelClr = isToday ? C_TODAY : C_LABEL;
                dc.setColor(xLabelClr, C_TRANS);
                dc.drawText(x + barW / 2, chartY + chartH + 3, Graphics.FONT_XTINY,
                            xLabel, Graphics.TEXT_JUSTIFY_CENTER);
            }
        }

        // ── Footer stats ──────────────────────────────────────
        var best    = _model.getBestDay();
        var avgVal  = _model.getAvgPerDay(dateRange);
        var statsY  = h - MARGIN_BOTTOM + 14;
        dc.setColor(C_LABEL, C_TRANS);
        dc.drawText(cx - 45, statsY, Graphics.FONT_XTINY, "Best",
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx + 45, statsY, Graphics.FONT_XTINY, "Avg/" + dateRange.toString() + "d",
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(C_WHITE, C_TRANS);
        dc.drawText(cx - 45, statsY + 12, Graphics.FONT_TINY, best.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx + 45, statsY + 12, Graphics.FONT_TINY, avgVal.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── BACK hint ─────────────────────────────────────────
        dc.setColor(C_AXIS, C_TRANS);
        dc.drawText(cx, h - 4, Graphics.FONT_XTINY, "BACK → Main",
                    Graphics.TEXT_JUSTIFY_CENTER);
    }

    function onHide() as Void { }

    // ── Private helpers ───────────────────────────────────────

    //! Find maximum value in the data array.
    private function _maxOf(data as Lang.Array) as Lang.Number {
        var m = 0;
        for (var i = 0; i < data.size(); i++) {
            var v = data[i] as Lang.Number;
            if (v > m) { m = v; }
        }
        return m;
    }

    //! Return the X-axis label for a given moment.
    //! For 7-day range: 2-char DOW ("Mo", "Tu", …)
    //! For longer ranges: 2-char day-of-month ("01"…"31")
    private function _xLabel(m as Time.Moment, range as Lang.Number) as Lang.String {
        var info = Gregorian.info(m, Time.FORMAT_SHORT);
        if (range <= 7) {
            var days = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"];
            var dow  = info.day_of_week;
            return (dow >= 1 && dow <= 7) ? days[dow - 1] : "?";
        }
        return info.day.format("%02d");
    }

    //! Cycle range: current → shorter
    static function _prevRange(r as Lang.Number) as Lang.Number {
        if (r == 30) { return 14; }
        if (r == 14) { return 7;  }
        return 30;
    }

    //! Cycle range: current → longer
    static function _nextRange(r as Lang.Number) as Lang.Number {
        if (r == 7)  { return 14; }
        if (r == 14) { return 30; }
        return 7;
    }

}
