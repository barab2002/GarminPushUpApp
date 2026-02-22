// ============================================================
// MainView.mc - Primary status screen
//
// Renders on the full watch display. Shows:
//   • Circular arc progress indicator (outer ring)
//   • Large push-up total in the center
//   • Goal / remaining count below
//   • Today's count and 7-day average at the bottom
//   • For date-mode goals: pace needed vs. current pace
//
// Navigation hints (drawn as small icons/text):
//   SELECT / DOWN arrow  → Quick Add screen
//   UP arrow             → Graph screen
//   MENU                 → Settings
// ============================================================

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class MainView extends WatchUi.View {

    private var _model as AppModel;

    // Colors used throughout the main screen
    private static const C_BG       = Graphics.COLOR_BLACK;
    private static const C_WHITE    = Graphics.COLOR_WHITE;
    private static const C_GREEN    = Graphics.COLOR_GREEN;
    private static const C_ORANGE   = Graphics.COLOR_ORANGE;
    private static const C_DK_GRAY  = Graphics.COLOR_DK_GRAY;
    private static const C_LT_GRAY  = Graphics.COLOR_LT_GRAY;
    private static const C_TRANS    = Graphics.COLOR_TRANSPARENT;

    function initialize(model as AppModel) {
        View.initialize();
        _model = model;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        // Fully custom drawing – no XML layout
    }

    function onShow() as Void {
        // Force redraw every time the view becomes visible (e.g. returning
        // from Quick Add or Graph so the new totals are reflected immediately)
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w  = dc.getWidth();    // e.g. 260 on Fenix 7 Pro
        var h  = dc.getHeight();   // e.g. 260
        var cx = w / 2;
        var cy = h / 2;

        // ── Background ────────────────────────────────────────
        dc.setColor(C_BG, C_BG);
        dc.clear();

        // ── Circular progress arc ─────────────────────────────
        _drawProgressArc(dc, cx, cy, w);

        // ── Central total count ───────────────────────────────
        var totalStr = _model.totalPushups.toString();
        dc.setColor(C_WHITE, C_TRANS);
        dc.drawText(cx, cy - 16, Graphics.FONT_NUMBER_HOT, totalStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── Goal / Remaining line ─────────────────────────────
        var remaining = _model.goalCount - _model.totalPushups;
        if (remaining < 0) { remaining = 0; }
        var goalLine = Lang.format("$1$ / $2$", [
            _model.totalPushups.toString(),
            _formatNum(_model.goalCount)
        ]);
        dc.setColor(C_LT_GRAY, C_TRANS);
        dc.drawText(cx, cy + 22, Graphics.FONT_XTINY, goalLine,
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Progress percentage ───────────────────────────────
        var pct    = _model.getProgressPct();
        var pctStr = pct.toString() + "%";
        var pctClr = (pct >= 100) ? C_ORANGE : C_GREEN;
        dc.setColor(pctClr, C_TRANS);
        dc.drawText(cx, cy + 36, Graphics.FONT_TINY, pctStr,
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Date-goal pace row ────────────────────────────────
        if (_model.goalType.equals(AppModel.GOAL_DATE)) {
            _drawPaceRow(dc, cx, cy, w, h);
        }

        // ── Bottom stats: Today | 7d avg ──────────────────────
        _drawBottomStats(dc, cx, h);

        // ── Navigation hints ─────────────────────────────────
        _drawNavHints(dc, w, h);
    }

    // ----------------------------------------------------------
    // Sub-draw helpers
    // ----------------------------------------------------------

    //! Draw the outer ring: dark background arc + colored progress arc.
    private function _drawProgressArc(
        dc  as Graphics.Dc,
        cx  as Lang.Number,
        cy  as Lang.Number,
        w   as Lang.Number
    ) as Void {
        var radius = (w / 2) - 8;    // leave a small margin
        var thick  = 10;
        dc.setPenWidth(thick);

        // Full background ring
        dc.setColor(C_DK_GRAY, C_TRANS);
        dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, 0, 360);

        // Progress arc: starts at 90° (12 o'clock), goes clockwise
        var pctF     = _model.getProgressPctFloat();
        var arcDeg   = (pctF * 360.0f / 100.0f).toNumber();
        if (arcDeg > 0) {
            var endAngle = 90 - arcDeg;  // clockwise = decreasing angle
            var clr = (pctF >= 100.0f) ? C_ORANGE : C_GREEN;
            dc.setColor(clr, C_TRANS);
            dc.drawArc(cx, cy, radius, Graphics.ARC_CLOCKWISE, 90, endAngle);
        }

        dc.setPenWidth(1);  // reset pen
    }

    //! For GOAL_DATE: show required pace vs current pace below the percentage.
    private function _drawPaceRow(
        dc  as Graphics.Dc,
        cx  as Lang.Number,
        cy  as Lang.Number,
        w   as Lang.Number,
        h   as Lang.Number
    ) as Void {
        var needed  = _model.getRequiredPace();
        var current = _model.getCurrentPace();
        var daysLeft = _model.getDaysRemaining();

        var paceStr = Lang.format("Need $1$/d  Cur $2$/d", [needed.toString(), current.toString()]);
        dc.setColor(C_LT_GRAY, C_TRANS);
        dc.drawText(cx, cy + 52, Graphics.FONT_XTINY, paceStr,
                    Graphics.TEXT_JUSTIFY_CENTER);

        if (daysLeft >= 0) {
            dc.drawText(cx, cy + 64, Graphics.FONT_XTINY,
                        daysLeft.toString() + " days left",
                        Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    //! Draw bottom stat bar: today's count and 7-day average.
    private function _drawBottomStats(
        dc as Graphics.Dc,
        cx as Lang.Number,
        h  as Lang.Number
    ) as Void {
        var todayVal = _model.getTodayTotal();
        var avgVal   = _model.getAvgPerDay(7);

        // Separator line
        dc.setColor(C_DK_GRAY, C_TRANS);
        dc.setPenWidth(1);
        dc.drawLine(cx - 60, h - 42, cx + 60, h - 42);

        // Stats text
        dc.setColor(C_LT_GRAY, C_TRANS);
        dc.drawText(cx - 35, h - 38, Graphics.FONT_XTINY, "Today",
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx + 35, h - 38, Graphics.FONT_XTINY, "7d avg",
                    Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(C_WHITE, C_TRANS);
        dc.drawText(cx - 35, h - 26, Graphics.FONT_TINY, todayVal.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx + 35, h - 26, Graphics.FONT_TINY, avgVal.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);
    }

    //! Draw tiny navigation hints at edges of the screen.
    private function _drawNavHints(
        dc as Graphics.Dc,
        w  as Lang.Number,
        h  as Lang.Number
    ) as Void {
        dc.setColor(C_DK_GRAY, C_TRANS);
        // "▲" hint at top center → Graph
        dc.drawText(w / 2, 4, Graphics.FONT_XTINY, "▲ Graph",
                    Graphics.TEXT_JUSTIFY_CENTER);
        // "▼ / SEL" hint → Quick Add
        dc.drawText(w / 2, h - 14, Graphics.FONT_XTINY, "▼/● Add",
                    Graphics.TEXT_JUSTIFY_CENTER);
    }

    // ----------------------------------------------------------
    // Utility
    // ----------------------------------------------------------

    //! Format a large number with comma separators for readability.
    private function _formatNum(n as Lang.Number) as Lang.String {
        if (n < 1000) { return n.toString(); }
        var thousands = n / 1000;
        var hundreds  = n - thousands * 1000;
        return Lang.format("$1$,$2$", [thousands.toString(), hundreds.format("%03d")]);
    }

    function onHide() as Void { }
}
