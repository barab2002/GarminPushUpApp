// ============================================================
// MainDelegate.mc - Input handler for the Main screen
//
// Button mapping:
//   SELECT  → Push QuickAddView (log push-ups)
//   DOWN    → Push QuickAddView
//   UP      → Push GraphView
//   MENU    → Push Settings menu
//   BACK    → Exit app (default behaviour)
// ============================================================

import Toybox.Lang;
import Toybox.WatchUi;

class MainDelegate extends WatchUi.BehaviorDelegate {

    private var _model as AppModel;

    function initialize(model as AppModel) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    //! SELECT button → Quick Add
    function onSelect() as Lang.Boolean {
        _openQuickAdd();
        return true;
    }

    //! DOWN button → Quick Add
    function onNextPage() as Lang.Boolean {
        _openQuickAdd();
        return true;
    }

    //! UP button → Graph
    function onPreviousPage() as Lang.Boolean {
        WatchUi.pushView(
            new GraphView(_model),
            new GraphDelegate(_model),
            WatchUi.SLIDE_LEFT
        );
        return true;
    }

    //! MENU (long press UP on some devices) → Settings
    function onMenu() as Lang.Boolean {
        _openSettings();
        return true;
    }

    // ── Private helpers ───────────────────────────────────────

    private function _openQuickAdd() as Void {
        WatchUi.pushView(
            new QuickAddView(_model),
            new QuickAddDelegate(_model),
            WatchUi.SLIDE_UP
        );
    }

    private function _openSettings() as Void {
        // Build settings menu and push it
        var menu = new WatchUi.Menu2({:title => "Settings"});

        // 1. Goal type toggle
        var gtLabel = _model.goalType.equals(AppModel.GOAL_DATE)
            ? "Goal: Date" : "Goal: Count";
        menu.addItem(new WatchUi.MenuItem(gtLabel, null, :goalType, null));

        // 2. Goal count cycles through presets
        menu.addItem(new WatchUi.MenuItem(
            "Target: " + _model.goalCount.toString(),
            "push-ups", :goalCount, null));

        // 3. End date (only relevant for date mode)
        var edLabel = (_model.targetDate != null)
            ? "End: " + (_model.targetDate as Lang.String)
            : "End Date: None";
        menu.addItem(new WatchUi.MenuItem(edLabel, null, :endDate, null));

        // 4. Reset tracking (keep settings)
        menu.addItem(new WatchUi.MenuItem("Reset Tracking", "keeps goal", :resetTracking, null));

        // 5. Reset everything
        menu.addItem(new WatchUi.MenuItem("Reset ALL", "clears settings", :resetAll, null));

        // 6. About
        menu.addItem(new WatchUi.MenuItem("About", "v1.0.0", :about, null));

        WatchUi.pushView(menu, new SettingsMenuDelegate(_model), WatchUi.SLIDE_DOWN);
    }

}
