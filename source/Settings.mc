import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

// ALL WATCH FACE SETTINGS.
// Change them in the on-watch menu (SettingsMenu.mc) or in Garmin Connect.
// Initial values: resources/settings/properties.xml (and DEFAULTS below).
module Settings {
    const DEFAULTS = {
        "leftSlot" => 1,        // left field: numbers from Data.mc (1 = weather)
        "rightSlot" => 2,       // right field (2 = steps)
        "battery" => 0,         // 0 icon and %, 1 bar on the left, 2 off
        "timeStyle" => 0,       // 0 classic, 1 light, 2 heavy, 3 seal, 4 red hours
        "hourFormat" => 0,      // 0 = 24h, 1 = 12h, 2 = as the watch
        "theme" => 0,           // 0 auto, 1 always day, 2 always night
        "nightStart" => 20,
        "nightEnd" => 8,
        "tempUnit" => 0,        // 0 C, 1 F, 2 as the watch
        "showDate" => true,
        "levels" => true,       // earning levels, the button and the levels screen
        "levelS" => -1,         // -1 = earned, 0-4 = fixed (also when levels = false)
        "levelM" => -1,
        "levelE" => -1,
        "garden" => true,       // level rewards (branch, mountains, lanterns)
        "gold" => true,         // golden parts of the sign at level 4
        "shine" => true,        // shine of the sign at Master level
        "stepGoal" => 0,        // 0 = goal from levels, 1 = Garmin goal
        "kcalGoal" => 500,      // active calories
        "calGoal" => 2200,      // all calories; set it like in the Garmin app
        "iconAnim" => true,     // moving icons
        "hourAnim" => true,     // sign painting on the full hour
        "goalAnim" => true      // achievement animations
    };

    var cache as Dictionary = {};

    function get(key) {
        if (!cache.hasKey(key)) {
            var v = null;
            try { v = Application.Properties.getValue(key); } catch (e) { v = null; }
            cache.put(key, v == null ? DEFAULTS[key] : v);
        }
        return cache[key];
    }

    function set(key, value) {
        cache.put(key, value);
        Application.Properties.setValue(key, value);
    }

    // after settings change on the phone
    function reload() { cache = {}; }

    function isNight() {
        var theme = get("theme");
        if (theme != 0) { return theme == 2; }
        var h = System.getClockTime().hour;
        var from = get("nightStart");
        var to = get("nightEnd");
        return from > to ? (h >= from || h < to) : (h >= from && h < to);
    }
}
