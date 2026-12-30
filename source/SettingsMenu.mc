import Toybox.Lang;
import Toybox.WatchUi;

// ON-WATCH SETTINGS MENU.
// New setting: add it in Settings.mc, here in list() and in resources/settings/.
module SettingsMenu {
    function slots() {
        return [[0, Rez.Strings.OptNone], [1, Rez.Strings.WxNone], [2, Rez.Strings.Steps], [3, Rez.Strings.Heart], [4, Rez.Strings.Calories],
                [5, Rez.Strings.Active], [6, Rez.Strings.Distance], [7, Rez.Strings.FloorsSlot], [8, Rez.Strings.CatMin],
                [9, Rez.Strings.Body], [10, Rez.Strings.Stress], [11, Rez.Strings.Messages], [12, Rez.Strings.Battery]];
    }

    // [key, title, options]; options == null means an on/off switch
    function list() as Array<Array> {
        var levels = [[-1, Rez.Strings.OptAuto], [0, "0"], [1, "1"], [2, "2"], [3, "3"], [4, "4"]];
        return [
            ["leftSlot", Rez.Strings.SetLeft, slots()],
            ["rightSlot", Rez.Strings.SetRight, slots()],
            ["timeStyle", Rez.Strings.SetTimeStyle, [[0, Rez.Strings.OptClassic], [1, Rez.Strings.OptLight], [2, Rez.Strings.OptHeavy],
                                           [3, Rez.Strings.OptSeal], [4, Rez.Strings.OptRedHour]]],
            ["hourFormat", Rez.Strings.SetHourFormat, [[0, "24h"], [1, "12h"], [2, Rez.Strings.OptSystem]]],
            ["battery", Rez.Strings.SetBattery, [[0, Rez.Strings.OptIcon], [1, Rez.Strings.OptBar], [2, Rez.Strings.OptOff]]],
            ["theme", Rez.Strings.SetTheme, [[0, Rez.Strings.OptAuto], [1, Rez.Strings.OptDay], [2, Rez.Strings.OptNight]]],
            ["nightStart", Rez.Strings.SetNightStart, numbers([18, 19, 20, 21, 22, 23])],
            ["nightEnd", Rez.Strings.SetNightEnd, numbers([5, 6, 7, 8, 9])],
            ["tempUnit", Rez.Strings.SetTemp, [[0, "°C"], [1, "°F"], [2, Rez.Strings.OptSystem]]],
            ["showDate", Rez.Strings.SetDate, null],
            ["levels", Rez.Strings.SetLevels, null],
            ["levelS", Rez.Strings.SetLevelS, levels],
            ["levelM", Rez.Strings.SetLevelM, levels],
            ["levelE", Rez.Strings.SetLevelE, levels],
            ["garden", Rez.Strings.SetGarden, null],
            ["gold", Rez.Strings.SetGold, null],
            ["shine", Rez.Strings.SetShine, null],
            ["stepGoal", Rez.Strings.SetStepGoal, [[0, Rez.Strings.OptFromLevels], [1, "Garmin"]]],
            ["kcalGoal", Rez.Strings.SetKcalGoal, numbers([200, 300, 400, 500, 600, 800, 1000])],
            ["calGoal", Rez.Strings.SetCalGoal, numbers([1500, 1800, 2000, 2200, 2500, 2800, 3000, 3500])],
            ["iconAnim", Rez.Strings.SetIconAnim, null],
            ["hourAnim", Rez.Strings.SetHourAnim, null],
            ["goalAnim", Rez.Strings.SetGoalAnim, null]
        ] as Array<Array>;
    }

    function numbers(values) {
        var out = [];
        for (var i = 0; i < values.size(); i++) { out.add([values[i], values[i].toString()]); }
        return out;
    }

    function name(option) {
        return option instanceof Lang.String ? option : Style.txt(option);
    }

    function current(key, options as Array<Array>) {
        var value = Settings.get(key);
        for (var i = 0; i < options.size(); i++) {
            if (options[i][0] == value) { return name(options[i][1]); }
        }
        return value.toString();
    }

    function create() {
        var menu = new WatchUi.Menu2({:title => Style.txt(Rez.Strings.SetTitle)});
        var all = list();
        if (Settings.get("levels")) {
            menu.addItem(new WatchUi.MenuItem(Style.txt(Rez.Strings.Levels), null, "show", null));
        }
        for (var i = 0; i < all.size(); i++) {
            var key = all[i][0];
            var title = Style.txt(all[i][1]);
            if (all[i][2] == null) {
                menu.addItem(new WatchUi.ToggleMenuItem(title, null, key, Settings.get(key), null));
            } else {
                menu.addItem(new WatchUi.MenuItem(title, current(key, all[i][2] as Array<Array>), key, null));
            }
        }
        menu.addItem(new WatchUi.MenuItem(Style.txt(Rez.Strings.SetReset), null, "reset", null));
        return menu;
    }
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }

    function onSelect(item) {
        var key = item.getId() as String;
        if (key.equals("show")) {
            Levels.check();
            WatchUi.pushView(new LevelsView(), new WatchUi.BehaviorDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (key.equals("reset")) {
            WatchUi.pushView(new WatchUi.Confirmation(Style.txt(Rez.Strings.SetResetAsk)),
                             new ResetDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (item instanceof WatchUi.ToggleMenuItem) {
            Settings.set(key, item.isEnabled());
            return;
        }
        var all = SettingsMenu.list();
        for (var i = 0; i < all.size(); i++) {
            if (!key.equals(all[i][0])) { continue; }
            var menu = new WatchUi.Menu2({:title => item.getLabel()});
            var options = all[i][2] as Array<Array>;
            for (var j = 0; j < options.size(); j++) {
                menu.addItem(new WatchUi.MenuItem(SettingsMenu.name(options[j][1]), null,
                                                  options[j][0], null));
            }
            WatchUi.pushView(menu, new ChoiceDelegate(item, key), WatchUi.SLIDE_LEFT);
        }
    }
}

// pick one option from the list
class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var _parent;
    private var _key;

    function initialize(parent, key) {
        Menu2InputDelegate.initialize();
        _parent = parent;
        _key = key;
    }

    function onSelect(item) {
        Settings.set(_key, item.getId());
        _parent.setSubLabel(item.getLabel());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class ResetDelegate extends WatchUi.ConfirmationDelegate {
    function initialize() { ConfirmationDelegate.initialize(); }

    function onResponse(response) {
        if (response == WatchUi.CONFIRM_YES) { Levels.reset(); }
        return true;
    }
}
