import Toybox.Application;
import Toybox.WatchUi;

class SachiApp extends Application.AppBase {
    private var _view = null;

    function initialize() { AppBase.initialize(); }

    function getInitialView() {
        _view = new SachiView();
        return [ _view, new SachiDelegate(_view) ];
    }

    // settings menu on the watch
    function getSettingsView() {
        return [ SettingsMenu.create(), new SettingsDelegate() ];
    }

    // settings changed on the phone
    function onSettingsChanged() {
        Settings.reload();
        if (_view != null) { _view.refresh(); }
        WatchUi.requestUpdate();
    }
}

// press and hold the top right corner to toggle the levels screen
class SachiDelegate extends WatchUi.WatchFaceDelegate {
    private var _view;

    function initialize(view) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(evt) {
        var p = evt.getCoordinates();
        if (Settings.get("levels") && p[0] > 270 && p[1] < 160) {
            _view.toggle();
            return true;
        }
        return false;
    }
}
