// ============================================================
// GraphDelegate.mc - Input handling for the Graph screen
//
// UP   → shorter date range (cycles 30→14→7)
// DOWN → longer  date range (cycles 7→14→30)
// BACK → pop view, return to Main
// ============================================================

import Toybox.Lang;
import Toybox.WatchUi;

class GraphDelegate extends WatchUi.BehaviorDelegate {

    private var _model as AppModel;
    private var _view  as GraphView?;

    function initialize(model as AppModel) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    function setView(view as GraphView) as Void {
        _view = view;
    }

    //! UP → shorter range
    function onPreviousPage() as Lang.Boolean {
        if (_view == null) { return false; }
        (_view as GraphView).dateRange = GraphView._prevRange((_view as GraphView).dateRange);
        WatchUi.requestUpdate();
        return true;
    }

    //! DOWN → longer range
    function onNextPage() as Lang.Boolean {
        if (_view == null) { return false; }
        (_view as GraphView).dateRange = GraphView._nextRange((_view as GraphView).dateRange);
        WatchUi.requestUpdate();
        return true;
    }

    //! BACK → return to Main screen
    function onBack() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

}
