// ============================================================
// CustomCounterDelegate.mc - Input for Custom Count entry
//
// UP        → +1 (count)
// DOWN      → -1 (count)
// SELECT    → confirm: call back to QuickAddDelegate, pop view
// BACK      → cancel: just pop view
//
// Note: Garmin's BehaviorDelegate does not expose key-held
// events in a standard cross-device way, so increments of ±10
// are not reliably implementable here. The hint text in the
// view mentions ±10 as aspirational; on most devices only ±1
// per press will occur.
// ============================================================

import Toybox.Lang;
import Toybox.WatchUi;

class CustomCounterDelegate extends WatchUi.BehaviorDelegate {

    private var _model   as AppModel;
    private var _view    as CustomCounterView?;
    private static const MIN_COUNT as Lang.Number = 1;
    private static const MAX_COUNT as Lang.Number = 999;

    function initialize(model as AppModel) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    //! Attach the view (called after both objects are constructed).
    function setView(view as CustomCounterView) as Void {
        _view = view;
    }

    //! UP → increment count
    function onPreviousPage() as Lang.Boolean {
        _adjust(1);
        return true;
    }

    //! DOWN → decrement count
    function onNextPage() as Lang.Boolean {
        _adjust(-1);
        return true;
    }

    //! SELECT → confirm and pass count back to the QuickAddDelegate
    function onSelect() as Lang.Boolean {
        if (_view == null) { return false; }
        var cnt = (_view as CustomCounterView).count;

        // Pop this view first, then delegate to QuickAddDelegate
        WatchUi.popView(WatchUi.SLIDE_RIGHT);

        // The QuickAddDelegate is now on top; reach it via the app stack.
        // Because we can't easily hold a reference across push/pop, we
        // call addPushups directly on the model and handle the milestone here.
        var milestone = _model.addPushups(cnt);
        if (milestone > 0) {
            _triggerMilestone(milestone);
        }
        // Request update so QuickAddView refreshes
        WatchUi.requestUpdate();
        return true;
    }

    //! BACK → cancel without adding
    function onBack() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    // ── Helpers ───────────────────────────────────────────────

    private function _adjust(delta as Lang.Number) as Void {
        if (_view == null) { return; }
        var v = (_view as CustomCounterView);
        v.count += delta;
        if (v.count < MIN_COUNT) { v.count = MIN_COUNT; }
        if (v.count > MAX_COUNT) { v.count = MAX_COUNT; }
        WatchUi.requestUpdate();
    }

    private function _triggerMilestone(pct as Lang.Number) as Void {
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
