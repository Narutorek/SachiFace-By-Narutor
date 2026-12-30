import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.Time;

// Levels 0-4. A ring has 3 segments: goal = +1, bad day = -1, full = next level.
// BAD_DAYS bad days in a row take a whole level away.
module Levels {
    const STEPS = [4000, 7000, 10000, 12000];
    const MINUTES = [5, 10, 15, 20]; // daily
    const SLEEP = [70, 80, 90, 90];
    const BAD_DAYS = 2;
    // used instead of the sleep score: highest Body Battery of the morning
    const BATTERY_GOALS = [60, 70, 80, 80];
    var fromBattery = false;

    var cache as Dictionary = {}; // storage is read once, then cached

    function read(key) {
        if (!cache.hasKey(key)) {
            var v = Application.Storage.getValue(key);
            cache.put(key, v == null ? 0 : v);
        }
        return cache[key];
    }
    function save(key, v) {
        cache.put(key, v);
        Application.Storage.setValue(key, v);
    }

    // list of credited days (prevents double counting)
    function credited(key, legacy, start) {
        var list = read(key);
        var all = list instanceof Lang.Array ? list.slice(0, null) : [];
        all = all.add(read(legacy));
        for (var i = 0; i < all.size(); i++) {
            var d = all[i] - start;
            if (d <= 43200 && d >= -43200) { return true; }
        }
        return false;
    }
    function credit(key, day) {
        var list = read(key);
        var all = list instanceof Lang.Array ? list.slice(0, null) : [];
        all = all.add(day);
        if (all.size() > 8) { all = all.slice(all.size() - 8, null); }
        save(key, all);
    }

    function minuteGoal() {
        return read("doneM") == Time.today().value() && read("goalM") > 0 ? read("goalM") : target(MINUTES, "M");
    }

    // level shown on the face: from settings or earned
    function level(id) {
        // a manually set level also works when levels are turned off
        var fixed = Settings.get("level" + id);
        if (fixed >= 0) { return fixed; }
        return Settings.get("levels") ? read("lv" + id) : 0;
    }

    // clears progress (settings menu)
    function reset() {
        Application.Storage.clearValues();
        cache = {};
    }

    // goal needed for the NEXT level
    function target(table as Array<Number>, id) {
        var lv = level(id);
        return table[lv > 3 ? 3 : lv];
    }

    // level ups wait for their animation: S = 1, M = 2, E = 4
    function queueLevel(id) {
        var bit = id.equals("S") ? 1 : id.equals("M") ? 2 : 4;
        save("pendL", read("pendL") | bit);
    }

    function apply(id, good, bad) {
        var lv = read("lv" + id);
        var pr = read("pr" + id);
        var streak = 0; // bad days in a row, a good or average day clears it
        if (good) {
            pr++;
            if (pr >= 3) {
                if (lv < 4) { lv++; if (Settings.get("level" + id) < 0) { queueLevel(id); } pr = lv == 4 ? 3 : 0; } else { pr = 3; }
            }
        } else if (bad) {
            streak = read("bd" + id) + 1;
            if (pr > 0) { pr--; }
            if (streak >= BAD_DAYS && lv > 0) {
                lv--;
                pr = 0;
                streak = 0;
                drop(id);
            }
        }
        save("bd" + id, streak);
        save("lv" + id, lv);
        save("pr" + id, pr);
    }

    // after a lost level: cancel its pending animation, Master can be celebrated again
    function drop(id) {
        var bit = id.equals("S") ? 1 : id.equals("M") ? 2 : 4;
        save("pendL", read("pendL") & (7 - bit));
        save("mistrz", 0);
    }

    // today's step goal: the same on the face and in the levels
    function stepGoal() {
        return read("doneS") == Time.today().value() ? read("goalS") : target(STEPS, "S");
    }

    // credits a goal as soon as it is reached (once a day)
    function check() {
        if (!Settings.get("levels")) {
            // levels off: count nothing and don't penalise that time
            var start = Time.today().value() - 7200;
            if (read("from") != start) {
                save("from", start);
                save("bdS", 0);
                save("bdM", 0);
                save("bdE", 0);
            }
            return;
        }
        history(); // settle previous days first
        var info = ActivityMonitor.getInfo();
        var today = Time.today().value();
        if (info.steps != null && read("doneS") != today && info.steps >= target(STEPS, "S")) {
            save("goalS", target(STEPS, "S"));
            save("doneS", today);
            credit("cS", today);
            apply("S", true, false);
        }
        if (info.activeMinutesDay != null && read("doneM") != today
                && info.activeMinutesDay.total >= target(MINUTES, "M")) {
            save("goalM", target(MINUTES, "M"));
            save("doneM", today);
            credit("cM", today);
            apply("M", true, false);
        }
    }

    (:modern)
    function sleepScore() {
        if ((Toybox has :Complications) && (Toybox.Complications has :COMPLICATION_TYPE_SLEEP_SCORE)) {
            try {
                var score = Toybox.Complications.getComplication(
                    new Toybox.Complications.Id(Toybox.Complications.COMPLICATION_TYPE_SLEEP_SCORE)).value;
                fromBattery = false;
                return score;
            } catch (e) { } // this watch has no sleep score
        }
        return morningBattery();
    }
    (:legacy)
    function sleepScore() { return morningBattery(); }

    // highest Body Battery between 3:00 and 11:00, null when the watch was not worn
    function morningBattery() {
        fromBattery = true;
        if (!((Toybox has :SensorHistory) && (SensorHistory has :getBodyBatteryHistory))) { return null; }
        var today = Time.today().value();
        var it = SensorHistory.getBodyBatteryHistory({:period => new Time.Duration(86400)});
        var best = null;
        var s = it.next();
        while (s != null) {
            if (s.data != null && s.when != null) {
                var t = s.when.value() - today;
                if (t >= 10800 && t <= 39600 && (best == null || s.data > best)) { best = s.data; }
            }
            s = it.next();
        }
        return best == null ? null : best.toNumber();
    }

    // call sleepScore() first: it decides which goals apply
    function sleepGoal() { return target(fromBattery ? BATTERY_GOALS : SLEEP, "E"); }

    // was the watch worn last night (heart rate samples 1:00-6:00)
    function wornAtNight(today) {
        if (!((Toybox has :SensorHistory) && (SensorHistory has :getHeartRateHistory))) { return true; }
        var it = SensorHistory.getHeartRateHistory({:period => new Time.Duration(86400)});
        var n = 0;
        var s = it.next();
        while (s != null && n < 3) {
            if (s.data != null && s.when != null) {
                var t = s.when.value() - today;
                if (t >= 3600 && t <= 21600) { n++; }
            }
            s = it.next();
        }
        return n >= 3;
    }

    function update(hour) {
        var today = Time.today().value();
        check();
        if (!Settings.get("levels")) { return; }

        // sleep: once a day, after 10:00 (Body Battery: after 11:00)
        if (hour >= 10 && read("sleepDay") != today) {
            var score = sleepScore();
            if (score == null || (fromBattery && hour < 11)) { return; }
            // same score without night heart rate = old reading, skip
            if (fromBattery || score != read("sleepLast") || wornAtNight(today)) {
                apply("E", score >= sleepGoal(), score < (fromBattery ? 40 : 60));
                save("sleepDay", today);
                save("sleepLast", score);
            }
        }
    }

    function history() {
        var today = Time.today().value();
        var from = read("from");
        if (from == 0) {
            save("from", today - 7200);
            return;
        }
        if (from >= today - 50000) { return; } // yesterday already settled
        var days = ActivityMonitor.getHistory();
        while (true) {
            var day = null; // oldest day not settled yet
            var start = today - 7200;
            for (var i = 0; i < days.size(); i++) {
                var h = days[i];
                if (h.startOfDay == null) { continue; }
                var t = h.startOfDay.value();
                if (t >= from && t < start) { day = h; start = t; }
            }
            if (day == null) { break; }

            if (day.steps != null && !credited("cS", "doneS", start)) {
                var goal = target(STEPS, "S");
                apply("S", day.steps >= goal, day.steps * 2 < goal);
            }
            // minutes: every day without the goal takes 1/3 of the ring
            if (day.activeMinutes != null && !credited("cM", "doneM", start)) {
                var need = target(MINUTES, "M");
                apply("M", day.activeMinutes.total >= need, day.activeMinutes.total < need);
            }
            from = start + 43200;
            save("from", from);
        }
    }

    // muted ink colours: rose, sea, violet
    function tint(id) {
        return id.equals("S") ? 0xB8506E : id.equals("M") ? 0x2F8F83 : 0x7A5A96;
    }

    function icon(dc, id, x, y, color, paper) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (id.equals("S")) { // heart
            var pts = [];
            for (var i = 0; i < 48; i++) { // smooth heart curve
                var t = i * Math.PI / 24;
                var sn = Math.sin(t);
                pts.add([x + 25.0 * sn * sn * sn,
                         y - 3 - 1.55 * (13 * Math.cos(t) - 5 * Math.cos(2 * t)
                                         - 2 * Math.cos(3 * t) - Math.cos(4 * t))]);
            }
            dc.fillPolygon(pts);
        } else if (id.equals("M")) { // bolt
            dc.fillPolygon([[x + 6, y - 27], [x - 16, y + 4], [x - 2, y + 4],
                            [x - 8, y + 27], [x + 17, y - 7], [x + 2, y - 7]]);
        } else { // eye
            var pts = [];
            for (var i = -16; i <= 16; i += 2) { // upper eyelid
                pts.add([x + i * 1.8, y - 18.0 * (1.0 - i * i / 256.0)]);
            }
            for (var i = 14; i >= -14; i -= 2) { // lower eyelid
                pts.add([x + i * 1.8, y + 18.0 * (1.0 - i * i / 256.0)]);
            }
            dc.fillPolygon(pts);
            dc.setColor(paper, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, 10);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, 5);
        }
    }

    function badge(dc, id, x, y, ink, paper, font, info) {
        var pr = Settings.get("level" + id) < 0 ? read("pr" + id) : (level(id) == 4 ? 3 : 0);
        dc.setPenWidth(10);
        for (var i = 0; i < 3; i++) {
            dc.setColor(i < pr ? tint(id) : (paper == Graphics.COLOR_BLACK ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_LT_GRAY), Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, 52, Graphics.ARC_CLOCKWISE, (444 - i * 120) % 360, (336 - i * 120) % 360);
        }
        icon(dc, id, x, y, tint(id), paper);
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + 74, font, "LVL " + level(id) + "/4", c);
        dc.drawText(x, y + 100, font, info, c);
    }

    function summary(dc, ink, paper, font) {
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 34, Style.big(), Style.txt(Rez.Strings.Levels),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var info = ActivityMonitor.getInfo();
        var steps = info.steps == null ? 0 : info.steps;
        var min = info.activeMinutesDay == null ? 0 : info.activeMinutesDay.total;
        var score = sleepScore();
        badge(dc, "S", 227, 118, ink, paper, font, steps + "/" + stepGoal());
        badge(dc, "M", 120, 270, ink, paper, font, min + "/" + minuteGoal());
        badge(dc, "E", 334, 270, ink, paper, font,
            (score == null ? "--" : score.toString()) + "/" + sleepGoal());
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }
}
