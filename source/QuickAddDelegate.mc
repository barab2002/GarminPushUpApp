// ============================================================
// QuickAddDelegate.mc - Input handling for the Quick Add screen
//
// UP/DOWN   → move selected option
// SELECT    → apply selected option
// BACK      → return to Main screen
//
// After a successful add:
//   1. Flash "+N" message in the view for 1.5 s (via timer)
//   2. Check for milestone crossing
//   3. If milestone: vibrate + push MilestoneView on top
// ============================================================

import Toybox.Attention;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class QuickAddDelegate extends WatchUi.BehaviorDelegate {

    private var _model as AppModel;
    private var _view  as QuickAddView;
    private var _flashTimer as Timer.Timer?;

    function initialize(model as AppModel) {
        BehaviorDelegate.initialize();
        _model = model;
        _view  = null as QuickAddView;  // set via setView() after construction
    }

    //! Called by PushUpApp/CIQ runtime; gives us a reference to our view.
    function setView(view as QuickAddView) as Void {
        _view = view;
    }

    //! UP → move selection up (wraps around)
    function onPreviousPage() as Lang.Boolean {
        if (_view == null) { return false; }
        (_view as QuickAddView).selectedIdx -= 1;
        if ((_view as QuickAddView).selectedIdx < 0) {
            (_view as QuickAddView).selectedIdx = QuickAddView.OPTION_COUNT - 1;
        }
        WatchUi.requestUpdate();
        return true;
    }

    //! DOWN → move selection down (wraps around)
    function onNextPage() as Lang.Boolean {
        if (_view == null) { return false; }
        (_view as QuickAddView).selectedIdx += 1;
        if ((_view as QuickAddView).selectedIdx >= QuickAddView.OPTION_COUNT) {
            (_view as QuickAddView).selectedIdx = 0;
        }
        WatchUi.requestUpdate();
        return true;
    }

    //! SELECT → apply the highlighted option
    function onSelect() as Lang.Boolean {
        if (_view == null) { return false; }
        var idx    = (_view as QuickAddView).selectedIdx;
        var amount = QuickAddView.OPTIONS_AMOUNTS[idx] as Lang.Number;

        if (amount == -1) {
            // ── Undo ──────────────────────────────────────────
            var undone = _model.undoLast();
            if (undone) {
                _showFlash("↩ Undone");
            }
        } else if (amount == 0) {
            // ── Custom count ──────────────────────────────────
            WatchUi.pushView(
                new CustomCounterView(_model),
                new CustomCounterDelegate(_model),
                WatchUi.SLIDE_LEFT
            );
        } else {
            // ── Fixed add ─────────────────────────────────────
            _doAdd(amount);
        }
        return true;
    }

    //! BACK → return to Main
    function onBack() as Lang.Boolean {
        _cancelFlashTimer();
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    // ─── Called by CustomCounterDelegate after user confirms a custom count ──
    function addCustomAmount(count as Lang.Number) as Void {
        _doAdd(count);
    }

    // ── Private helpers ───────────────────────────────────────

    private function _doAdd(count as Lang.Number) as Void {
        var milestone = _model.addPushups(count);
        _showFlash("+" + count.toString());
        if (milestone > 0) {
            _triggerMilestone(milestone);
        }
    }

    //! Show a brief confirmation flash message, auto-cleared after 1.5 s.
    private function _showFlash(msg as Lang.String) as Void {
        if (_view == null) { return; }
        (_view as QuickAddView).flashMessage = msg;
        WatchUi.requestUpdate();

        _cancelFlashTimer();
        _flashTimer = new Timer.Timer();
        (_flashTimer as Timer.Timer).start(method(:_clearFlash), 1500, false);
    }

    function _clearFlash() as Void {
        if (_view != null) {
            (_view as QuickAddView).flashMessage = "";
            WatchUi.requestUpdate();
        }
        _flashTimer = null;
    }

    private function _cancelFlashTimer() as Void {
        if (_flashTimer != null) {
            (_flashTimer as Timer.Timer).stop();
            _flashTimer = null;
        }
    }

    //! Vibrate and push the milestone celebration screen.
    private function _triggerMilestone(pct as Lang.Number) as Void {
        // Vibrate (device must have Attention module + vibration capability)
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(100, 300),
                new Attention.VibeProfile(0,   200),
                new Attention.VibeProfile(100, 300)
            ]);
        }
        WatchUi.pushView(
            new MilestoneView(pct),
            new MilestoneDelegate(),
            WatchUi.SLIDE_IMMEDIATE
        );
    }

}
