import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class TempoApp extends Application.AppBase {

    var _view as TempoView?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() {
        _view = new TempoView();
        return [_view];
    }

    // Called when the user saves settings in Garmin Connect.
    function onSettingsChanged() as Void {
        var view = _view;
        if (view != null) {
            view.onSettingsChanged();
        }
    }
}
