import Toybox.Application;
import Toybox.System;
import Toybox.WatchUi;

class SachiApp extends Application.AppBase {
    private var _view = null;

    function initialize() { AppBase.initialize(); }

    function getInitialView() {
        _view = new SachiView();
        return views(_view);
    }

    (:modern) private function views(view) { return [ view, new SachiDelegate(view) ]; }
    (:legacy) private function views(view) { return [ view ]; }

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
(:modern)
class SachiDelegate extends WatchUi.WatchFaceDelegate {
    private var _view;

    function initialize(view) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    function onPress(evt) {
        var p = evt.getCoordinates();
        var k = 454.0 / System.getDeviceSettings().screenWidth;
        if (Settings.get("levels") && p[0] * k > 270 && p[1] * k < 160) {
            _view.toggle();
            return true;
        }
        return false;
    }
}
