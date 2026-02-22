// ============================================================
// SettingsMenuDelegate.mc - Handler for the Settings Menu2
//
// Settings exposed:
//   :goalType      - toggle "count" ↔ "date"
//   :goalCount     - cycle through preset values
//   :endDate       - cycle through offset-from-today presets
//   :resetTracking - confirmation sub-menu
//   :resetAll      - confirmation sub-menu
//   :about         - simple info push
//
// After any setting change the model is saved immediately so
// changes survive even if the user force-quits the app.
// ============================================================

import Toybox.Lang;
import Toybox.WatchUi;

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _model as AppModel;

    // Preset goal-count options (cycles on repeated tap)
    private static const GOAL_COUNT_PRESETS as Lang.Array =
        [1000, 2500, 5000, 10000, 15000, 20000, 30000, 50000];

    // End-date offset options (days from today); 0 = "None"
    private static const DATE_OFFSET_PRESETS as Lang.Array =
        [0, 30, 60, 90, 180, 365];
    private static const DATE_OFFSET_LABELS as Lang.Array =
        ["None", "+30 days", "+60 days", "+90 days", "+180 days", "+1 year"];

    function initialize(model as AppModel) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    //! Called when the user selects a menu item.
    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();

        if (id == :goalType) {
            _cycleGoalType();

        } else if (id == :goalCount) {
            _cycleGoalCount();

        } else if (id == :endDate) {
            _cycleEndDate();

        } else if (id == :resetTracking) {
            _confirmAction("Reset tracking?", :confirmResetTracking);

        } else if (id == :resetAll) {
            _confirmAction("Reset ALL data?", :confirmResetAll);

        } else if (id == :about) {
            _showAbout();

        } else if (id == :confirmResetTracking) {
            _model.resetTracking();
            WatchUi.popView(WatchUi.SLIDE_DOWN);  // close confirm menu
            WatchUi.popView(WatchUi.SLIDE_DOWN);  // close settings menu

        } else if (id == :confirmResetAll) {
            _model.resetAll();
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }
    }

    //! BACK closes the settings menu and returns to Main.
    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

    // ── Private helpers ───────────────────────────────────────

    private function _cycleGoalType() as Void {
        if (_model.goalType.equals(AppModel.GOAL_COUNT)) {
            _model.goalType = AppModel.GOAL_DATE;
        } else {
            _model.goalType = AppModel.GOAL_COUNT;
        }
        _model.save();
        // Rebuild the settings menu to reflect the change
        _rebuildMenu();
    }

    private function _cycleGoalCount() as Void {
        var cur  = _model.goalCount;
        var next = GOAL_COUNT_PRESETS[0] as Lang.Number;  // fallback
        for (var i = 0; i < GOAL_COUNT_PRESETS.size(); i++) {
            if ((GOAL_COUNT_PRESETS[i] as Lang.Number) == cur) {
                var nextIdx = (i + 1) % GOAL_COUNT_PRESETS.size();
                next = GOAL_COUNT_PRESETS[nextIdx] as Lang.Number;
                break;
            }
        }
        _model.goalCount = next;
        _model.lastMilestone10 = 0;  // reset milestone tracker for new goal
        _model.save();
        _rebuildMenu();
    }

    private function _cycleEndDate() as Void {
        // Find current target date index
        var curIdx = 0;
        if (_model.targetDate != null) {
            // Find which preset matches (approximate: check closest offset)
            var today = AppModel.getTodayString();
            for (var i = 1; i < DATE_OFFSET_PRESETS.size(); i++) {
                var expectedDate = AppModel.dateFromToday(DATE_OFFSET_PRESETS[i] as Lang.Number);
                if (expectedDate.equals(_model.targetDate as Lang.String)) {
                    curIdx = i;
                    break;
                }
            }
            if (curIdx == 0) { curIdx = 0; }  // If no match, treat as "None"
        }

        var nextIdx  = (curIdx + 1) % DATE_OFFSET_PRESETS.size();
        var nextOff  = DATE_OFFSET_PRESETS[nextIdx] as Lang.Number;
        if (nextOff == 0) {
            _model.targetDate = null;
        } else {
            _model.targetDate = AppModel.dateFromToday(nextOff);
        }
        _model.save();
        _rebuildMenu();
    }

    //! Push a simple two-item Yes/No confirmation sub-menu.
    private function _confirmAction(prompt as Lang.String, yesId as Lang.Symbol) as Void {
        var menu = new WatchUi.Menu2({:title => prompt});
        menu.addItem(new WatchUi.MenuItem("Yes – confirm", null, yesId,    null));
        menu.addItem(new WatchUi.MenuItem("No – cancel",   null, :cancel,  null));
        WatchUi.pushView(menu, new ConfirmDelegate(self, yesId), WatchUi.SLIDE_UP);
    }

    private function _showAbout() as Void {
        var menu = new WatchUi.Menu2({:title => "About"});
        menu.addItem(new WatchUi.MenuItem("Push-Up Tracker", "v1.0.0", :noop, null));
        menu.addItem(new WatchUi.MenuItem("Mode A: Standalone", "no internet needed", :noop, null));
        menu.addItem(new WatchUi.MenuItem("Goal: " + _model.goalCount.toString(), null, :noop, null));
        menu.addItem(new WatchUi.MenuItem("Start: " + _model.startDate, null, :noop, null));
        WatchUi.pushView(menu, new SettingsMenuDelegate(_model), WatchUi.SLIDE_UP);
    }

    //! Pop and re-push the settings menu so item labels refresh.
    private function _rebuildMenu() as Void {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);

        var menu = new WatchUi.Menu2({:title => "Settings"});

        var gtLabel = _model.goalType.equals(AppModel.GOAL_DATE)
            ? "Goal: Date" : "Goal: Count";
        menu.addItem(new WatchUi.MenuItem(gtLabel, "tap to toggle", :goalType, null));

        menu.addItem(new WatchUi.MenuItem(
            "Target: " + _model.goalCount.toString(),
            "push-ups", :goalCount, null));

        var edLabel = (_model.targetDate != null)
            ? "End: " + (_model.targetDate as Lang.String)
            : "End Date: None";
        menu.addItem(new WatchUi.MenuItem(edLabel, "tap to change", :endDate, null));

        menu.addItem(new WatchUi.MenuItem("Reset Tracking", "keeps goal", :resetTracking, null));
        menu.addItem(new WatchUi.MenuItem("Reset ALL",      "clears settings", :resetAll, null));
        menu.addItem(new WatchUi.MenuItem("About",          "v1.0.0", :about, null));

        WatchUi.pushView(menu, new SettingsMenuDelegate(_model), WatchUi.SLIDE_IMMEDIATE);
    }

}

// ============================================================
// ConfirmDelegate - Handles Yes/No confirmation sub-menu
// ============================================================
class ConfirmDelegate extends WatchUi.Menu2InputDelegate {

    private var _parent as SettingsMenuDelegate;
    private var _yesId  as Lang.Symbol;

    function initialize(parent as SettingsMenuDelegate, yesId as Lang.Symbol) {
        Menu2InputDelegate.initialize();
        _parent = parent;
        _yesId  = yesId;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == _yesId) {
            // Trigger the confirmed action on parent
            _parent.onSelect(item);
        } else {
            // Cancel: just pop the confirm menu
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

}
