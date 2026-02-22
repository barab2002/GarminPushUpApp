// ============================================================
// QuickAddView.mc - Screen for logging push-up sets
//
// Displays a scrollable list of add-options. UP/DOWN moves the
// highlight, SELECT executes the action, BACK returns to Main.
//
// Options:
//   +5   +10   +20   +25   Custom (+N)   Undo
//
// After each add the view shows a brief "+N" confirmation flash
// by storing the last flash message and requesting a redraw.
// The milestone check + vibration is handled in the delegate.
//
// CUSTOM NUMBER entry:
//   Selecting "Custom" pushes a CustomCounterView where the
//   user dials in any count with UP/DOWN and confirms with SELECT.
// ============================================================

import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class QuickAddView extends WatchUi.View {

    // Public so the delegate can manipulate selection and flash
    var selectedIdx  as Lang.Number = 0;
    var flashMessage as Lang.String = "";

    private var _model as AppModel;

    // The fixed add-amounts (0 = custom, -1 = undo)
    static const OPTIONS_AMOUNTS as Lang.Array = [5, 10, 20, 25, 0, -1];
    static const OPTIONS_LABELS  as Lang.Array = ["+5", "+10", "+20", "+25", "Custom", "Undo"];
    static const OPTION_COUNT    as Lang.Number = 6;

    // ── Colors ────────────────────────────────────────────────
    private static const C_BG      = Graphics.COLOR_BLACK;
    private static const C_SEL_BG  = Graphics.COLOR_DK_BLUE;
    private static const C_WHITE   = Graphics.COLOR_WHITE;
    private static const C_GREEN   = Graphics.COLOR_GREEN;
    private static const C_ORANGE  = Graphics.COLOR_ORANGE;
    private static const C_DK_GRAY = Graphics.COLOR_DK_GRAY;
    private static const C_LT_GRAY = Graphics.COLOR_LT_GRAY;
    private static const C_TRANS   = Graphics.COLOR_TRANSPARENT;
    private static const C_RED     = Graphics.COLOR_RED;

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

        // Background
        dc.setColor(C_BG, C_BG);
        dc.clear();

        // ── Title row ─────────────────────────────────────────
        dc.setColor(C_LT_GRAY, C_TRANS);
        dc.drawText(cx, 6, Graphics.FONT_XTINY, "ADD PUSH-UPS", Graphics.TEXT_JUSTIFY_CENTER);

        // ── Today's running total ─────────────────────────────
        dc.setColor(C_WHITE, C_TRANS);
        dc.drawText(cx, 20, Graphics.FONT_TINY,
                    "Today: " + _model.getTodayTotal().toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);

        // ── Flash message (briefly shown after an add) ────────
        if (!flashMessage.equals("")) {
            dc.setColor(C_GREEN, C_TRANS);
            dc.drawText(cx, 38, Graphics.FONT_SMALL, flashMessage,
                        Graphics.TEXT_JUSTIFY_CENTER);
        }

        // ── Option list ───────────────────────────────────────
        // Show 5 items; if selectedIdx > 4 we scroll the window.
        // For 6 items total, we show a window of 5 centered on selected.
        var visCount = 5;
        // Window start: clamp so we always show `visCount` items
        var winStart = selectedIdx - (visCount / 2);
        if (winStart < 0) { winStart = 0; }
        if (winStart + visCount > OPTION_COUNT) { winStart = OPTION_COUNT - visCount; }
        if (winStart < 0) { winStart = 0; }

        var itemH    = 32;
        var listTop  = 58;  // y-start of first visible item

        for (var i = 0; i < visCount && (winStart + i) < OPTION_COUNT; i++) {
            var optIdx = winStart + i;
            var isSelected = (optIdx == selectedIdx);
            var itemY = listTop + i * itemH;

            // Highlight selected item background
            if (isSelected) {
                dc.setColor(C_SEL_BG, C_TRANS);
                dc.fillRectangle(cx - 80, itemY - 2, 160, itemH - 4);
            }

            // Determine label colour
            var label  = OPTIONS_LABELS[optIdx] as Lang.String;
            var amount = OPTIONS_AMOUNTS[optIdx] as Lang.Number;
            var clr;
            if (amount == -1) {
                clr = (_model.lastAddAmount > 0) ? C_ORANGE : C_DK_GRAY;
            } else if (isSelected) {
                clr = C_GREEN;
            } else {
                clr = C_WHITE;
            }
            dc.setColor(clr, C_TRANS);
            dc.drawText(cx, itemY + 4, Graphics.FONT_SMALL, label,
                        Graphics.TEXT_JUSTIFY_CENTER);
        }

        // ── Scroll indicators ─────────────────────────────────
        dc.setColor(C_DK_GRAY, C_TRANS);
        if (winStart > 0) {
            dc.drawText(cx, listTop - 14, Graphics.FONT_XTINY, "▲",
                        Graphics.TEXT_JUSTIFY_CENTER);
        }
        var winEnd = winStart + visCount - 1;
        if (winEnd < OPTION_COUNT - 1) {
            dc.drawText(cx, h - 16, Graphics.FONT_XTINY, "▼",
                        Graphics.TEXT_JUSTIFY_CENTER);
        }

        // ── Undo info line ────────────────────────────────────
        if (_model.lastAddAmount > 0) {
            dc.setColor(C_DK_GRAY, C_TRANS);
            dc.drawText(cx, h - 28, Graphics.FONT_XTINY,
                        "Undo: -" + _model.lastAddAmount.toString(),
                        Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    function onHide() as Void { }
}
