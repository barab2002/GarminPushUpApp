// ============================================================
// MilestoneView.mc - Full-screen milestone celebration
//
// Pushed on top of the current view whenever the user crosses
// a 10% progress boundary (10%, 20%, … 100%).
//
// Displays:
//   • Large percentage achieved
//   • "Take a progress photo! 📸" reminder
//   • Brief description of achievement
//   • Pulsing border ring (static, since we don't have animation)
//
// Dismissed by any button press (handled in MilestoneDelegate).
// The view vibrates via the delegate on first show (see delegate).
// ============================================================

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class MilestoneView extends WatchUi.View {

    private var _pct as Lang.Number;  // e.g. 50 for "50%"

    // Highlight color table – each milestone decile gets its own colour
    private static const MILESTONE_COLORS as Lang.Array = [
        Graphics.COLOR_LT_GRAY,   // 10%
        Graphics.COLOR_BLUE,      // 20%
        Graphics.COLOR_BLUE,      // 30%
        Graphics.COLOR_PURPLE,    // 40%
        Graphics.COLOR_ORANGE,    // 50%
        Graphics.COLOR_ORANGE,    // 60%
        Graphics.COLOR_YELLOW,    // 70%
        Graphics.COLOR_YELLOW,    // 80%
        Graphics.COLOR_GREEN,     // 90%
        Graphics.COLOR_RED        // 100%  🎉
    ];

    function initialize(pct as Lang.Number) {
        View.initialize();
        _pct = pct;
    }

    function onLayout(dc as Graphics.Dc) as Void { }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        // ── Background – full black ───────────────────────────
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // ── Pick milestone colour ─────────────────────────────
        var colorIdx = (_pct / 10) - 1;
        if (colorIdx < 0) { colorIdx = 0; }
        if (colorIdx >= MILESTONE_COLORS.size()) {
            colorIdx = MILESTONE_COLORS.size() - 1;
        }
        var accentColor = MILESTONE_COLORS[colorIdx] as Graphics.ColorType;

        // ── Decorative outer ring ─────────────────────────────
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(6);
        dc.drawArc(cx, cy, (w / 2) - 5, Graphics.ARC_CLOCKWISE, 0, 360);
        dc.setPenWidth(1);

        // ── Inner ring (thinner) ──────────────────────────────
        dc.setPenWidth(2);
        dc.drawArc(cx, cy, (w / 2) - 16, Graphics.ARC_CLOCKWISE, 0, 360);
        dc.setPenWidth(1);

        // ── Percentage (very large) ───────────────────────────
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy - 38, Graphics.FONT_NUMBER_HOT,
                    _pct.toString() + "%",
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── "MILESTONE!" label ────────────────────────────────
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 14, Graphics.FONT_SMALL, "MILESTONE!",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Photo reminder ────────────────────────────────────
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 34, Graphics.FONT_TINY, "Take a progress photo",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Camera icon placeholder ───────────────────────────
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy + 52, Graphics.FONT_SMALL, "[camera]",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Dismiss hint ──────────────────────────────────────
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 14, Graphics.FONT_XTINY, "Any button to dismiss",
                    Graphics.TEXT_JUSTIFY_CENTER);
    }

    function onHide() as Void { }
}
