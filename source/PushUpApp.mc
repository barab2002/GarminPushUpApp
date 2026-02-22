// ============================================================
// PushUpApp.mc - Application entry point
//
// Creates the shared AppModel, loads persisted state on start,
// saves on stop, and provides the initial view stack plus the
// Glance view for the watch face swipe panel.
// ============================================================

import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class PushUpApp extends Application.AppBase {

    // Shared model – all views/delegates access it via getApp()._model
    // or the static accessor getModel().
    hidden var _model as AppModel;

    function initialize() {
        AppBase.initialize();
        _model = new AppModel();
    }

    //! Called when the app is launched. Load persisted state.
    function onStart(state as Lang.Dictionary?) as Void {
        _model.load();
    }

    //! Called when the app is about to exit. Save any pending state.
    function onStop(state as Lang.Dictionary?) as Void {
        _model.save();
    }

    //! The first view shown when the app opens.
    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [new MainView(_model), new MainDelegate(_model)];
    }

    //! Glance view shown in the watch's swipe panel without launching the app.
    function getGlanceView() as [WatchUi.GlanceView] or Null {
        return [new GlanceView(_model)];
    }

    // ----------------------------------------------------------
    // Static convenience accessor so any delegate/view can reach
    // the model without passing it through every constructor chain.
    // ----------------------------------------------------------
    static function getModel() as AppModel {
        return (Application.getApp() as PushUpApp)._model;
    }

}
