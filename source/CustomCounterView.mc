// ============================================================
// CustomCounterView.mc - Dial-in a custom push-up count
//
// Shows a large number the user increments/decrements.
// Layout:
//   Center: current count (large font)
//   Below:  "▲ +1  ▼ -1  ● Confirm"
//   BACK:   cancel without adding
//
// Range: 1 – 999
// Starts at 10 (a sensible default for a set).
// ============================================================

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class CustomCounterView extends WatchUi.View {

    // The count being dialled; delegate reads/writes this.
    var count as Lang.Number = 10;

    private var _model as AppModel;

    private static const C_BG    = Graphics.COLOR_BLACK;
    private static const C_WHITE = Graphics.COLOR_WHITE;
    private static const C_GREEN = Graphics.COLOR_GREEN;
    private static const C_GRAY  = Graphics.COLOR_LT_GRAY;
    private static const C_TRANS = Graphics.COLOR_TRANSPARENT;

    function initialize(model as AppModel) {
        View.initialize();
        _model = model;
    }

    function onLayout(dc as Graphics.Dc) as Void { }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w  = dc.getWidth();
        var h  = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        dc.setColor(C_BG, C_BG);
        dc.clear();

        // Title
        dc.setColor(C_GRAY, C_TRANS);
        dc.drawText(cx, 8, Graphics.FONT_XTINY, "CUSTOM AMOUNT",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // Large count
        dc.setColor(C_GREEN, C_TRANS);
        dc.drawText(cx, cy - 20, Graphics.FONT_NUMBER_HOT, count.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Hint lines
        dc.setColor(C_GRAY, C_TRANS);
        dc.drawText(cx, cy + 32, Graphics.FONT_XTINY, "▲/▼  ±1    Hold ±10",
                    Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(cx, cy + 48, Graphics.FONT_XTINY, "● Add   BACK Cancel",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // Range reminder
        dc.drawText(cx, h - 14, Graphics.FONT_XTINY, "Range: 1 – 999",
                    Graphics.TEXT_JUSTIFY_CENTER);
    }

    function onHide() as Void { }
}
