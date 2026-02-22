// ============================================================
// MilestoneDelegate.mc - Input handler for milestone screen
//
// Any key press dismisses the celebration screen and returns
// to whatever was below it on the view stack.
// ============================================================

import Toybox.Lang;
import Toybox.WatchUi;

class MilestoneDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    //! SELECT / any confirm → dismiss
    function onSelect() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    //! BACK → dismiss
    function onBack() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    //! UP / DOWN (page change) → also dismiss
    function onPreviousPage() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    function onNextPage() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

    //! MENU → dismiss
    function onMenu() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }

}
