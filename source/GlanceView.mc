// ============================================================
// GlanceView.mc - Compact glance panel view
//
// Displayed in the Garmin watch's Glance/Widget swipe panel
// without launching the full app. Shows key metrics at a
// glance so the user can check progress quickly.
//
// Layout (compact height ~80px, full width):
//   Top:    "Push-Ups" label
//   Middle: Large total count
//   Bottom: Progress percentage + bar
// ============================================================

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class GlanceView extends WatchUi.GlanceView {

    private var _model as AppModel;

    function initialize(model as AppModel) {
        GlanceView.initialize();
        _model = model;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w   = dc.getWidth();
        var h   = dc.getHeight();
        var cx  = w / 2;

        // Background
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // App label
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, 4, Graphics.FONT_XTINY, "PUSH-UPS", Graphics.TEXT_JUSTIFY_CENTER);

        // Total (large)
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var totalStr = _model.totalPushups.toString();
        dc.drawText(cx, h / 2 - 14, Graphics.FONT_NUMBER_MILD, totalStr,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Percentage text
        var pct = _model.getProgressPct();
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h - 18, Graphics.FONT_XTINY, pct.toString() + "%",
                    Graphics.TEXT_JUSTIFY_CENTER);

        // Mini progress bar
        var barW = w - 20;
        var barH = 4;
        var barX = 10;
        var barY = h - 8;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(barX, barY, barW, barH);
        if (pct > 0) {
            var fillW = (barW * pct) / 100;
            if (fillW < 1) { fillW = 1; }
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(barX, barY, fillW, barH);
        }
    }

}
