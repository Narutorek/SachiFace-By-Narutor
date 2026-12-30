import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time.Gregorian;
import Toybox.Time;
import Toybox.UserProfile;

// Achievement animations
module Events {
    var lastMin = -1;
    // ANIMATION TEST: set "L" (level up), "F" (floors), "C" (calories), "W" (week),
    // "K" (steps), "T" (workout) or "M" (master). Keep "" on the watch.
    const TEST = "";
    const TEST_MASK = 7; // for "L": 1 steps, 2 minutes, 4 sleep; add them up for several at once

    // burned minus estimated resting calories (Mifflin-St Jeor); null without a profile
    function activeKcal(total) {
        var p = UserProfile.getProfile();
        if (total == null || p.weight == null || p.height == null || p.birthYear == null) { return null; }
        var year = Gregorian.info(Time.now(), Time.FORMAT_SHORT).year;
        var bmr = p.weight / 100.0 + 6.25 * p.height - 5 * (year - p.birthYear)
                + (p.gender == UserProfile.GENDER_MALE ? 5 : -161);
        var c = System.getClockTime();
        return (total - bmr * (c.hour * 60 + c.min) / 1440.0).toNumber();
    }

    var levelMask = 0; // which categories levelled up

    // returns the animation to show or null; each one once, in this order:
    // M master, L level up, K steps, F floors, C calories, W week, T workout
    function next() {
        if (!TEST.equals("")) { // simulator testing only
            levelMask = TEST_MASK;
            return TEST;
        }
        Levels.check();
        if (!Settings.get("goalAnim")) {
            if (Levels.read("pendL") > 0) { Levels.save("pendL", 0); }
            return null;
        }
        var info = ActivityMonitor.getInfo();
        var today = Time.today().value();
        if (Garden.master() && Levels.read("mistrz") == 0) {
            Levels.save("mistrz", 1);
            return "M";
        }
        if (Levels.read("pendL") > 0) {
            levelMask = Levels.read("pendL");
            Levels.save("pendL", 0);
            return "L";
        }
        if (info.steps != null && Levels.read("stepDay") != today && info.steps >= Data.stepGoal()) {
            Levels.save("stepDay", today);
            return "K";
        }
        if ((info has :floorsClimbed) && info.floorsClimbed != null && info.floorsClimbedGoal != null
                && info.floorsClimbedGoal > 0 && info.floorsClimbed >= info.floorsClimbedGoal
                && Levels.read("floorDay") != today) {
            Levels.save("floorDay", today);
            return "F";
        }
        if (Levels.read("kcalDay") != today) {
            var kcal = activeKcal(info.calories);
            if (kcal != null && kcal >= Settings.get("kcalGoal")) {
                Levels.save("kcalDay", today);
                return "C";
            }
        }
        if (info.activeMinutesWeek != null && info.activeMinutesWeekGoal != null
                && info.activeMinutesWeekGoal > 0
                && info.activeMinutesWeek.total >= info.activeMinutesWeekGoal) {
            var dow = (Gregorian.info(Time.now(), Time.FORMAT_SHORT).day_of_week + 5) % 7;
            var week = (today + 43200) / 86400 - dow; // Monday
            if (Levels.read("weekDone") != week) {
                Levels.save("weekDone", week);
                return "W";
            }
        }
        // activity history is checked once a minute
        var minute = System.getClockTime().min;
        if (minute != lastMin) {
            lastMin = minute;
            var last = 0;
            var it = UserProfile.getUserActivityHistory();
            var a = it.next();
            while (a != null) {
                if (a.startTime != null && a.startTime.value() > last) { last = a.startTime.value(); }
                a = it.next();
            }
            var seen = Levels.read("workout");
            if (seen == 0) {
                Levels.save("workout", last > 0 ? last : 1);
            } else if (last > seen) {
                Levels.save("workout", last);
                return "T";
            }
        }
        return null;
    }

    // goal: 0-24 the brush paints a circle, 22-27 the stamp lands,
    // 30-44 the caption slides in and the counter reaches the result
    function goal(dc, kind, s, bg) {
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var night = Settings.isNight();
        var shake = s == 27 ? 4 : s == 28 ? -3 : 0;
        dc.drawBitmap(shake, shake, bg);
        Garden.gold(dc, null, 1.0, null);

        var p = s / 24.0;
        if (p > 1) { p = 1.0; }
        p = p * p * (3 - 2 * p); // slow start and end
        Style.stroke(dc, 227, 227, 213, -20, 335 * p, 17, kind.equals("M") ? 0xD4A030 : 0xC41E1E, true);
        if (s > 14) { Garden.petals(dc, s - 14); }

        if (s >= 22) { stamp(dc, s, shake); }
        if (s < 27) { return; }
        var id = Rez.Strings.StampWorkout;
        if (kind.equals("K")) { id = Rez.Strings.StampSteps; }
        if (kind.equals("C")) { id = Rez.Strings.StampKcal; }
        if (kind.equals("M")) { id = Rez.Strings.StampMaster; }
        var name = Style.txt(id);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(350 + shake, 282 + shake, Style.fit(dc, name, 92, Style.mid(), Style.small()), name, c);

        if (s < 30) { return; }
        var up = s < 36 ? (36 - s) * (36 - s) * 2 : 0;
        var f = (s - 30) / 14.0;
        if (f > 1) { f = 1.0; }
        f = 1.0 - (1.0 - f) * (1.0 - f);
        var info = ActivityMonitor.getInfo();
        var title = Style.txt(Rez.Strings.GoalTitle);
        var value = Style.txt(Rez.Strings.Workout);
        if (kind.equals("K")) { value = (info.steps * f).toNumber() + " " + Style.txt(Rez.Strings.UnitSteps); }
        if (kind.equals("C")) { value = (activeKcal(info.calories) * f).toNumber() + " " + Style.txt(Rez.Strings.UnitKcal); }
        if (kind.equals("M")) { title = Style.txt(Rez.Strings.AllTitle); value = Style.txt(Rez.Strings.AllText); }
        dc.setColor(night ? 0x000000 : 0xF7F2E8, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(105, 350 + up, 244, 76, 18);
        dc.setPenWidth(2);
        dc.setColor(0xC41E1E, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(105, 350 + up, 244, 76, 18);
        dc.drawText(227, 373 + up, Style.mid(), title, c);
        dc.setColor(night ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(227, 404 + up, Style.small(), value, c);
    }

    // ---------- common ----------
    function isNight() { return Settings.isNight(); }
    function inkColor() { return isNight() ? 0xEEEAE0 : 0x161412; }
    function paperColor() { return isNight() ? 0x000000 : 0xF7F2E8; }

    function label(dc, x, y, font, str, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // red heading; a long one gets a smaller font
    function heading(dc, y, max, id) {
        var str = Style.txt(id);
        label(dc, 227, y, Style.fit(dc, str, max, Style.big(), Style.mid()), str, 0xC41E1E);
    }

    // 0..1 with a soft start and end
    function ease(s, start, len) {
        var p = (s - start) / len.toFloat();
        if (p < 0) { return 0.0; }
        if (p > 1) { return 1.0; }
        return p * p * (3 - 2 * p);
    }

    function draw(dc, kind, s, bg) {
        if (kind.equals("K") || kind.equals("T") || kind.equals("M")) {
            goal(dc, kind, s, bg);
            return;
        }
        dc.drawBitmap(0, 0, Style.res(isNight() ? Rez.Drawables.PaperNight : Rez.Drawables.Paper));
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        if (kind.equals("L")) { levelUp(dc, s); }
        else if (kind.equals("F")) { pagoda(dc, s); }
        else if (kind.equals("C")) { flame(dc, s); }
        else { sunrise(dc, s); }
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }

    // the stamp lands (s = 22..27)
    (:zoom)
    function stamp(dc, s, shake) {
        var k = s < 27 ? 1.0 + (27 - s) * 0.2 : 1.0;
        var t = new Graphics.AffineTransform();
        t.scale(k, k);
        dc.drawBitmap2(350 - 60 * k + shake, 282 - 60 * k + shake, Style.res(Rez.Drawables.Stamp),
            {:transform => t, :filterMode => Graphics.FILTER_MODE_BILINEAR});
    }
    (:flat)
    function stamp(dc, s, shake) {
        var up = s < 27 ? (27 - s) * 14 : 0;
        dc.drawBitmap(290 + shake, 222 + shake - up, Style.res(Rez.Drawables.Stamp));
    }

    // the small sign on the level up screen
    (:zoom)
    function smallSign(dc, s) {
        // small sign on the dot
        var k = 0.5 * (0.6 + 0.4 * ease(s, 0, 10));
        var t = new Graphics.AffineTransform();
        t.scale(k, k);
        var opts = {:transform => t, :filterMode => Graphics.FILTER_MODE_BILINEAR};
        dc.drawBitmap2(227 + (128 - 227) * k, 108 + (92 - 200) * k, Style.res(Rez.Drawables.Dot), opts);
        dc.drawBitmap2(227 + (119 - 227) * k, 108 + (54 - 200) * k, Style.res(Rez.Drawables.Ink),
            {:transform => t, :tintColor => inkColor(), :filterMode => Graphics.FILTER_MODE_BILINEAR});
        // golden parts of the sign (level 4) on this screen too
        var parts = [["S", 54, 118], ["M", 118, 198], ["E", 198, 346]] as Array<Array>;
        for (var i = 0; i < 3; i++) {
            if (!Garden.isGold(parts[i][0] as String)) { continue; }
            var top = 108 + ((parts[i][1] as Number) - 200) * k;
            var h = ((parts[i][2] as Number) - (parts[i][1] as Number)) * k;
            dc.setClip(0, top.toNumber(), 454, h.toNumber() + 1);
            dc.drawBitmap2(227 + (119 - 227) * k, 108 + (54 - 200) * k, Style.res(Rez.Drawables.Gold), opts);
            dc.clearClip();
        }
    }
    (:flat)
    function smallSign(dc, s) {
        // small sign on the dot (pre-scaled bitmaps, slides in from above)
        var k = 0.5;
        var y0 = 108 - ((1.0 - ease(s, 0, 10)) * 30).toNumber();
        dc.drawBitmap(227 + (128 - 227) * k, y0 + (92 - 200) * k, Style.res(Rez.Drawables.DotSmall));
        dc.drawBitmap(227 + (119 - 227) * k, y0 + (54 - 200) * k,
            Style.res(isNight() ? Rez.Drawables.InkSmallNight : Rez.Drawables.InkSmall));
        // golden parts of the sign (level 4) on this screen too
        var parts = [["S", 54, 118], ["M", 118, 198], ["E", 198, 346]] as Array<Array>;
        for (var i = 0; i < 3; i++) {
            if (!Garden.isGold(parts[i][0] as String)) { continue; }
            var top = y0 + ((parts[i][1] as Number) - 200) * k;
            var h = ((parts[i][2] as Number) - (parts[i][1] as Number)) * k;
            dc.setClip(0, top.toNumber(), 454, h.toNumber() + 1);
            dc.drawBitmap(227 + (119 - 227) * k, y0 + (54 - 200) * k, Style.res(Rez.Drawables.GoldSmall));
            dc.clearClip();
        }
    }

    // ---------- level up: the sign, with a ring for every levelled category ----------
    function levelUp(dc, s) {
        var ids = [];
        var names = [];
        var all = ["S", "M", "E"];
        var allNames = [Rez.Strings.CatSteps, Rez.Strings.CatMin, Rez.Strings.CatSleep];
        for (var i = 0; i < 3; i++) {
            if ((levelMask & (1 << i)) != 0) {
                ids.add(all[i]);
                names.add(allNames[i]);
            }
        }
        var n = ids.size();
        if (n == 0) { return; }

        smallSign(dc, s);

        var title = Style.txt(n == 1 ? Rez.Strings.Lvl1 : n == 2 ? Rez.Strings.Lvl2 : Rez.Strings.Lvl3);
        var drop = ((1.0 - ease(s, 4, 10)) * 30).toNumber();
        if (s >= 4) { label(dc, 227, 212 - drop, Style.big(), title, 0xC41E1E); }

        for (var i = 0; i < n; i++) {
            var x = 227 + (2 * i - (n - 1)) * 55;
            var start = 10 + i * 9;
            var p = ease(s, start, 16);
            if (p <= 0) { continue; }
            var color = Levels.tint(ids[i]);
            Style.stroke(dc, x, 290, 45, 0, 360 * p, 10, color, p < 1);
            if (s >= start + 10) {
                Levels.icon(dc, ids[i], x, 290, color, paperColor());
                label(dc, x, 353, Style.small(), Style.txt(names[i]), inkColor());
                label(dc, x, 382, Style.mid(), "LVL " + Levels.level(ids[i]) + "/4", color);
            }
        }
    }

    // ---------- floors: a pagoda built storey by storey ----------
    function pagoda(dc, s) {
        dc.setColor(0xC41E1E, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(227, 215, (95 * ease(s, 0, 14)).toNumber());
        var roof = isNight() ? 0x3A5A8C : 0x1C1A18;
        for (var i = 0; i < 5; i++) {
            var p = ease(s, 6 + i * 6, 8);
            if (p <= 0) { break; }
            var y = 374 - i * 45 - ((1.0 - p) * 70).toNumber();
            var w = 190 - i * 26;
            var body = w / 2;
            dc.setColor(0x8E1B16, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(227 - body / 2, y - 24, body, 24);
            dc.setColor(0xF3D9A0, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(227 - 5, y - 18, 10, 14);
            dc.setColor(roof, Graphics.COLOR_TRANSPARENT);
            var h = w / 2;
            dc.fillPolygon([[227 - h, y - 33], [227 - h + 18, y - 31], [227 - body / 2 + 4, y - 46],
                            [227 + body / 2 - 4, y - 46], [227 + h - 18, y - 31], [227 + h, y - 33],
                            [227 + h - 14, y - 21], [227 - h + 14, y - 21]]);
        }
        if (s >= 38) { // spire
            dc.setColor(0xC9A04A, Graphics.COLOR_TRANSPARENT);
            var top = 148 - (34 * ease(s, 38, 8)).toNumber();
            dc.fillRectangle(225, top, 4, 150 - top);
            dc.fillCircle(227, top, 6);
        }
        var info = ActivityMonitor.getInfo();
        var floors = info.floorsClimbed == null ? 0 : info.floorsClimbed;
        heading(dc, 66, 296, Rez.Strings.FloorsTitle);
        label(dc, 227, 410, Style.big(), Style.txt(Rez.Strings.Floors) + ": " + (floors * ease(s, 6, 36)).toNumber(), inkColor());
    }

    // ---------- calories: flame ----------
    function fire(dc, cx, cy, r, s, color) {
        var shape = [[0.0, -1.25], [0.2, -0.72], [0.46, -0.86], [0.46, -0.4], [0.7, -0.5], [0.74, 0.08],
                     [0.62, 0.5], [0.34, 0.76], [0.0, 0.84], [-0.34, 0.76], [-0.64, 0.48], [-0.74, 0.06],
                     [-0.56, -0.34], [-0.42, -0.16], [-0.4, -0.72], [-0.16, -0.54]];
        var pts = [];
        for (var i = 0; i < shape.size(); i++) {
            var x = shape[i][0];
            var y = shape[i][1];
            if (y < 0) { // only the flame tongues flicker
                x += 0.05 * Math.sin(s * 0.7 + i);
                y += 0.09 * Math.sin(s * 0.9 + i * 2);
            }
            pts.add([cx + x * r, cy + y * r]);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
    }

    function flame(dc, s) {
        var r = 115 * ease(s, 0, 18);
        if (r > 2) {
            fire(dc, 227, 242, r, s, 0xC41E1E);
            fire(dc, 227, 242 + r * 0.26, r * 0.66, s + 3, 0xF07820);
            fire(dc, 227, 242 + r * 0.46, r * 0.38, s + 6, 0xFFD060);
        }
        dc.setColor(0xF07820, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < 10; i++) { // sparks
            var up = (s * (4 + i % 3) + i * 37) % 230;
            if (s > 10) {
                dc.fillCircle(227 + (i - 5) * 26 + 8 * Math.sin(s * 0.3 + i), 330 - up, 2 + i % 3);
            }
        }
        var kcal = activeKcal(ActivityMonitor.getInfo().calories);
        if (kcal == null) { kcal = Settings.get("kcalGoal"); }
        heading(dc, 66, 296, Rez.Strings.KcalTitle);
        label(dc, 227, 402, Style.big(), (kcal * ease(s, 6, 36)).toNumber() + " kcal", inkColor());
    }

    // ---------- week: sun rising over Fuji, 7 days light up ----------
    function sunrise(dc, s) {
        var sunY = 390 - (185 * ease(s, 0, 26)).toNumber();
        dc.setColor(0xC41E1E, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(227, sunY, 82);
        var ray = ease(s, 22, 12);
        if (ray > 0) {
            dc.setPenWidth(5);
            for (var i = 0; i <= 8; i++) {
                var a = Math.PI * i / 8;
                var c = Math.cos(a);
                var n = Math.sin(a);
                dc.drawLine(227 + c * 96, sunY - n * 96, 227 + c * (96 + 30 * ray), sunY - n * (96 + 30 * ray));
            }
        }
        dc.setColor(0x243E66, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[0, 424], [60, 392], [150, 292], [190, 244], [206, 232], [248, 232], [264, 244],
                        [304, 292], [394, 392], [454, 424], [454, 454], [0, 454]]);
        dc.setColor(0xF4F0E6, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[165, 274], [190, 244], [206, 232], [248, 232], [264, 244], [289, 274],
                        [268, 268], [258, 290], [240, 270], [226, 296], [210, 272], [192, 290], [184, 268]]);
        for (var i = 0; i < 7; i++) {
            dc.setColor(s >= 26 + i * 3 ? 0xFFC850 : 0x4C6490, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(149 + i * 26, 382, s >= 26 + i * 3 ? 9 : 6);
        }
        var week = ActivityMonitor.getInfo().activeMinutesWeek;
        var min = week == null ? 0 : week.total;
        heading(dc, 48, 260, Rez.Strings.WeekTitle);
        label(dc, 227, 418, Style.mid(), (min * ease(s, 20, 26)).toNumber() + " " + Style.txt(Rez.Strings.Minutes), 0xF4F0E6);
    }
}
