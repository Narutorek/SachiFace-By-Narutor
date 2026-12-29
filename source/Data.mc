import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Weather;

// SIDE FIELD DATA.
// How to add a new item:
//   1. give it a new number below,
//   2. add an "else if" branch in get(),
//   3. add its name to every language.xml,
//   4. add it to slots() in SettingsMenu.mc and to resources/settings/settings.xml.
module Data {
    enum {
        NONE = 0, WEATHER = 1, STEPS = 2, HEART = 3, CALORIES = 4, ACTIVE_KCAL = 5,
        DISTANCE = 6, FLOORS = 7, MINUTES = 8, BODY_BATTERY = 9, STRESS = 10,
        NOTIFICATIONS = 11, BATTERY = 12
    }

    // step goal used on the face and in the animation
    function stepGoal() {
        if (Settings.get("levels") && Settings.get("stepGoal") == 0) { return Levels.stepGoal(); }
        var goal = ActivityMonitor.getInfo().stepGoal;
        return goal == null || goal <= 0 ? 8000 : goal;
    }

    // returns {:label, :value, :sub, :done, :pct (0..1 for the arc), :level (0..1 for the icon), :weather}
    // or null when the field should be empty. weather = last weather reading
    function get(type, weather) as Dictionary? {
        var info = ActivityMonitor.getInfo();
        var d = {:value => "--", :sub => null, :done => false, :pct => null, :level => null, :weather => null} as Dictionary;
        if (type == WEATHER) {
            var kind = null;
            if (weather != null) {
                if (weather.temperature != null) { d[:value] = temperature(weather.temperature); }
                if (weather.condition != null) { kind = conditionKind(weather.condition); }
            }
            var names = {"sun" => Rez.Strings.WxSun, "partly" => Rez.Strings.WxPartly,
                         "cloud" => Rez.Strings.WxCloud, "rain" => Rez.Strings.WxRain,
                         "snow" => Rez.Strings.WxSnow, "storm" => Rez.Strings.WxStorm,
                         "fog" => Rez.Strings.WxFog, "wind" => Rez.Strings.WxWind};
            d[:label] = Style.txt(kind == null ? Rez.Strings.WxNone : names[kind]);
            d[:weather] = kind;
        } else if (type == STEPS) {
            d[:label] = Style.txt(Rez.Strings.Steps);
            goalValue(d, info.steps == null ? 0 : info.steps, stepGoal());
        } else if (type == HEART) {
            d[:label] = Style.txt(Rez.Strings.Heart);
            var hr = heartRate();
            if (hr != null) { d[:value] = hr.toString(); }
            d[:sub] = "bpm";
        } else if (type == CALORIES) {
            d[:label] = Style.txt(Rez.Strings.Calories);
            // Connect IQ has no access to the Garmin calorie goal, so it is a setting
            goalValue(d, info.calories == null ? 0 : info.calories, Settings.get("calGoal"));
        } else if (type == ACTIVE_KCAL) {
            d[:label] = Style.txt(Rez.Strings.Active);
            var kcal = Events.activeKcal(info.calories);
            if (kcal != null) { goalValue(d, kcal < 0 ? 0 : kcal, Settings.get("kcalGoal")); }
        } else if (type == DISTANCE) {
            d[:label] = Style.txt(Rez.Strings.Distance);
            var miles = System.getDeviceSettings().distanceUnits == System.UNIT_STATUTE;
            var cm = info.distance == null ? 0 : info.distance;
            d[:value] = (cm / (miles ? 160934.4 : 100000.0)).format("%.1f");
            d[:sub] = miles ? "mi" : "km";
        } else if (type == FLOORS) {
            d[:label] = Style.txt(Rez.Strings.FloorsSlot);
            if ((info has :floorsClimbed) && info.floorsClimbed != null) {
                goalValue(d, info.floorsClimbed, info.floorsClimbedGoal);
            }
        } else if (type == MINUTES) {
            d[:label] = Style.txt(Rez.Strings.CatMin);
            if (info.activeMinutesWeek != null) {
                goalValue(d, info.activeMinutesWeek.total, info.activeMinutesWeekGoal);
            }
        } else if (type == BODY_BATTERY) {
            d[:label] = Style.txt(Rez.Strings.Body);
            if ((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory)) {
                sample(d, SensorHistory.getBodyBatteryHistory({:period => 1}), true);
            }
        } else if (type == STRESS) {
            d[:label] = Style.txt(Rez.Strings.Stress);
            if ((Toybox has :SensorHistory) && (SensorHistory has :getStressHistory)) {
                sample(d, SensorHistory.getStressHistory({:period => 1}), false);
            }
        } else if (type == NOTIFICATIONS) {
            d[:label] = Style.txt(Rez.Strings.Messages);
            var count = System.getDeviceSettings().notificationCount;
            d[:value] = count.toString();
            d[:level] = count > 0 ? 1.0 : 0.0;
        } else if (type == BATTERY) {
            d[:label] = Style.txt(Rez.Strings.Battery);
            var bat = System.getSystemStats().battery;
            d[:value] = bat.format("%d") + "%";
            d[:pct] = bat / 100.0;
        } else {
            return null;
        }
        if (d[:level] == null) {
            // no goal and no scale (heart rate, distance) = full icon
            d[:level] = d[:pct] != null ? d[:pct]
                      : (type == HEART || type == DISTANCE ? 1.0 : 0.0);
        }
        return d;
    }

    function goalValue(d as Dictionary, value, goal) {
        d[:value] = value.toString();
        if (goal == null || goal <= 0) { return; }
        d[:done] = value >= goal;
        d[:sub] = d[:done] ? Style.txt(Rez.Strings.Done) : Style.txt(Rez.Strings.Of) + " " + goal;
        d[:pct] = d[:done] ? 1.0 : value.toFloat() / goal;
    }

    function sample(d as Dictionary, iterator, showArc) {
        var s = iterator.next();
        if (s == null || s.data == null) { return; }
        d[:value] = s.data.format("%d");
        d[:level] = s.data / 100.0;
        if (showArc) { d[:pct] = s.data / 100.0; }
    }

    function heartRate() {
        var a = Activity.getActivityInfo();
        if (a != null && a.currentHeartRate != null) { return a.currentHeartRate; }
        var s = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (s != null && s.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) { return s.heartRate; }
        return null;
    }

    function temperature(celsius) {
        var unit = Settings.get("tempUnit");
        var f = unit == 1 || (unit == 2
                && System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE);
        return f ? (celsius * 9 / 5.0 + 32).format("%d") + "°F" : celsius.format("%d") + "°C";
    }

    // Garmin weather condition => icon name
    function conditionKind(c) {
        switch (c) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                return "sun";
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
                return "partly";
            case Weather.CONDITION_MOSTLY_CLOUDY:
            case Weather.CONDITION_CLOUDY:
                return "cloud";
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_SHOWERS:
                return "rain";
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
                return "snow";
            case Weather.CONDITION_THUNDERSTORMS:
                return "storm";
            case Weather.CONDITION_FOG:
                return "fog";
            case Weather.CONDITION_WINDY:
                return "wind";
        }
        return null;
    }
}
