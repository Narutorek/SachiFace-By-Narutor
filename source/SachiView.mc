import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;
import Toybox.Weather;

// MAIN SCREEN. Layout (454 x 454):
//   y=30 date, y=166..276 side fields (x=78 and x=376: label, value, icon, goal), y=370 time, y=422 battery,
//   right arc = progress of the right field, left arc = battery (optional),
//   (339,70) levels button. Settings.mc decides what is enabled.
class SachiView extends WatchUi.WatchFace {
    private var _canvas = new Canvas();
    private var _bg;
    private var _timer = null;
    private var _step = -1;        // -1 = no animation
    private var _wipe = 0;         // theme change frames

    // strokes of the sign in writing order: x1, y1, x2, y2, direction (1 = rightwards)
    private const STROKES = [
        [192, 88, 262, 106, 1], [218, 56, 238, 125, 0], [120, 122, 334, 144, 1],
        [196, 142, 214, 169, 0], [238, 142, 272, 182, 0], [169, 178, 293, 197, 1],
        [144, 236, 313, 256, 1], [218, 197, 239, 344, 0]];
    private var _grow = -1;        // garden painting frame
    private var _growFrom = null; // category => level before the level up
    private var _weather = null;
    private var _dot = null;
    private var _outline = null;
    private const DAY_PAPER = 0xF7F2E8;
    private var _night = null;
    private var _ink = Graphics.COLOR_BLACK;
    private var _paper = 0xF7F2E8;
    private var _sleep = false;
    private var _lastMin = -1;
    private var _fill = -1;        // step arc fill frame
    private var _wantFill = true;
    private var _glint = -1;       // Master shine frame
    private var _kind = null;      // achievement animation
    private var _levels = false;   // levels view
    private const RED = 0xC41E1E;
    private const GREY = 0x807868;
    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function initialize() { WatchFace.initialize(); }

    private var _lang = null;
    private var _frame = 0;       // icon animation frame
    private var _live = false;     // some icon wants to move
    private var _idle = false;     // the idle timer is running

    function onUpdate(screen) {
        var dc = _canvas.set(screen);
        // reload texts after a language change
        var lang = System.getDeviceSettings().systemLanguage;
        if (lang != _lang) {
            _lang = lang;
            Style.cache = {};
        }
        var clock = System.getClockTime();
        var cx = dc.getWidth() / 2;

        // Always-On: black background and a shifting clock (AMOLED protection)
        if (_sleep && System.getDeviceSettings().requiresBurnInProtection) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            var shift = (clock.min % 5) * 4 - 8;
            if (_outline == null) { _outline = WatchUi.loadResource(Rez.Drawables.Outline); }
            dc.drawBitmap(119 + shift, 54 + shift, _outline);
            dc.setColor(Settings.isNight() ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx + shift, 372 + shift, Clock.font(), Clock.text(), CENTER);
            return;
        }

        if (clock.min != _lastMin) {
            _lastMin = clock.min;
            Levels.update(clock.hour);
            _weather = Weather.getCurrentConditions();
        }

        // night mode per settings; only one background in memory at a time
        var night = Settings.isNight();
        var themeChanged = _night != null && night != _night;
        // a full hour (or the first glance after it) starts the animation
        var stamp = Time.today().value() + clock.hour * 3600;
        if (Settings.get("hourAnim") && stamp != Levels.read("hour") && !_levels && canAnimate()) {
            Levels.save("hour", stamp);
            startAnimation(themeChanged ? 8 : 0);
        }
        if (_step < 0 && _grow < 0 && !_levels && canAnimate()) {
            var kind = Events.next();
            if (kind != null) {
                startAnimation(0);
                _kind = kind;
            }
        }
        if (night != _night) {
            _night = night;
            _bg = null;
            Style.cache = {}; // keep the images of one theme only
            _dot = null;
            _bg = WatchUi.loadResource(night ? Rez.Drawables.BgNight : Rez.Drawables.Bg);
            _ink = night ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
            _paper = night ? Graphics.COLOR_BLACK : DAY_PAPER;
        }
        dc.setColor(_paper, _paper);
        dc.clear();
        if (_levels && Settings.get("levels")) {
            dc.drawBitmap(0, 0, Style.res(_night ? Rez.Drawables.PaperNight : Rez.Drawables.Paper));
            Levels.summary(dc, _ink, _paper, Style.small());
            dc.drawBitmap(339, 70, Style.res(Rez.Drawables.SealX));
            return;
        }
        if (_step >= 0) {
            drawAnimation(dc); // the whole screen belongs to the animation, no data
            return;
        }
        dc.drawBitmap(0, 0, _bg);
        var master = Garden.master();
        // new level: the garden element is painted in once
        if (_step < 0 && _grow < 0 && canAnimate()) { startGrow(); }
        Garden.gold(dc, _grow >= 0 ? _growFrom : null, _grow / 40.0, STROKES);
        if (_glint >= 0) { Garden.shine(dc, _glint); }
        // after a glance the brush paints the arc from zero
        if (_wantFill && _step < 0 && _grow < 0 && canAnimate()) { startFill(); }
        if (Settings.get("garden")) {
            Garden.draw(dc, _night, _grow >= 0 ? _growFrom : null, _grow / 40.0);
        }
        // Date
        if (Settings.get("showDate")) {
            var d = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            var days = [Rez.Strings.D0, Rez.Strings.D1, Rez.Strings.D2, Rez.Strings.D3,
                        Rez.Strings.D4, Rez.Strings.D5, Rez.Strings.D6];
            var date = Style.txt(days[d.day_of_week - 1]) + " · " + d.day.format("%02d") + "." + d.month.format("%02d");
            text(dc, cx, 30, Style.mid(), date, _ink);
        }

        _live = false;
        drawSlot(dc, 78, Settings.get("leftSlot"), false);
        drawSlot(dc, 376, Settings.get("rightSlot"), true);
        // idle animation (moving icons, Master shine) only while the screen is awake
        var shine = master && Settings.get("shine");
        if ((shine || _live) && _timer == null && canAnimate()) {
            _glint = shine ? 0 : -1;
            _idle = true;
            _timer = new Timer.Timer();
            _timer.start(method(:onTick), 70, true);
        }

        Clock.draw(dc, cx, 370, _ink, _paper);

        var bat = System.getSystemStats().battery;
        var batteryStyle = Settings.get("battery");
        if (batteryStyle == 0) {
            // "label" so the battery doesn't get lost on the waves
            dc.setColor(_paper, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(178, 408, 100, 28, 14);
            drawBattery(dc, 188, 413, bat);
            text(dc, 250, 422, Style.small(), bat.format("%d") + "%", bat <= 20 ? RED : _ink);
        } else if (batteryStyle == 1) {
            drawBatteryArc(dc, bat / 100.0);
        }

        if (Settings.get("levels")) {
            drawSeal(dc);
        }
    }

    // battery as a brush stroke on the left, bottom to top
    private function drawBatteryArc(dc, pct) {
        dc.setPenWidth(2);
        dc.setColor(_night ? 0x333333 : 0xD8D0C0, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(227, 227, 216, Graphics.ARC_COUNTER_CLOCKWISE, 150, 224);
        Style.stroke(dc, 227, 227, 216, 224, -74 * pct, 11,
                     pct <= 0.2 ? RED : (_night ? 0xEEEAE0 : 0x161412), pct < 1.0);
    }

    // icon: 1-5 bars, thresholds 20/40/60/80%
    private function drawBattery(dc, x, y, bat) {
        var bars = bat <= 20 ? 1 : bat <= 40 ? 2 : bat <= 60 ? 3 : bat <= 80 ? 4 : 5;
        dc.setPenWidth(2);
        dc.setColor(_ink, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x, y, 36, 18, 3);
        dc.fillRectangle(x + 37, y + 5, 3, 8);
        dc.setColor(bars == 1 ? RED : _ink, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < bars; i++) {
            dc.fillRectangle(x + 4 + i * 6, y + 4, 4, 10);
        }
    }

    // progress of the right field: red stroke from bottom to top
    private function drawGoalArc(dc, pct) {
        dc.setPenWidth(2);
        dc.setColor(_night ? 0x333333 : 0xD8D0C0, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(227, 227, 216, Graphics.ARC_COUNTER_CLOCKWISE, 316, 36);
        Style.stroke(dc, 227, 227, 216, -44, 80 * pct, 13, RED, pct < 1.0);
    }

    // one side field (data from Data.mc)
    private function drawSlot(dc, x, type, right) {
        var data = Data.get(type, _weather);
        if (data == null) { return; }
        var d = data as Dictionary;
        if (right && d[:pct] != null) { drawGoalArc(dc, (d[:pct] as Float) * fillLevel()); }
        // the same place and font size for every field and language
        text(dc, x, 166, Style.small(), d[:label] as String, RED);
        text(dc, x, 198, Style.big(), d[:value] as String, _ink);
        var kind = d[:weather];
        if (type == Data.WEATHER) {
            if (kind == null) { return; }
            var icon = kind.equals("wind") ? "fog" : kind;
            if (_night && kind.equals("sun")) { icon = "moon"; }
            if (_night && kind.equals("partly")) { icon = "partlyn"; }
            drawWeather(dc, x, Style.weather(icon, _night));
            return;
        }
        var frame = -1;
        if (Settings.get("iconAnim") && Icons.animates(type, d)) {
            _live = true;
            if (_idle) { frame = _frame / 2; }
        }
        // the icon fills up together with the arc after a glance
        Icons.draw(dc, type, x, 234, (d[:level] as Float) * fillLevel(), d[:done] == true && _fill < 0,
                   frame, _ink, _paper);
        if (d[:sub] != null) {
            text(dc, x, 266, Style.small(), d[:sub] as String, d[:done] ? RED : GREY);
        }
    }

    // the levels button: only where the face can be touched
    (:modern) private function drawSeal(dc) { dc.drawBitmap(339, 70, Style.res(Rez.Drawables.Seal)); }
    (:legacy) private function drawSeal(dc) { }

    (:zoom) private function drawWeather(dc, x, bmp) {
        var t = new Graphics.AffineTransform();
        t.scale(0.72, 0.72);
        dc.drawBitmap2(x - dc.units(bmp.getWidth()) * 0.36, 238 - dc.units(bmp.getHeight()) * 0.36, bmp,
                       {:transform => t, :filterMode => Graphics.FILTER_MODE_BILINEAR});
    }
    (:flat) private function drawWeather(dc, x, bmp) { // pre-scaled icons
        dc.drawBitmap(x - dc.units(bmp.getWidth()) / 2, 238 - dc.units(bmp.getHeight()) / 2, bmp);
    }

    // movement of the sign in the hourly animation: scale (modern) or vertical shift (legacy)
    (:zoom) private function signMotion(s) {
        if (s >= 36) { return s == 36 ? 0.95 : s == 37 ? 1.04 : 1.0; }
        if (s < 29) { return 1.36; }
        var t = (s - 28) / 7.0;
        return 1.36 - 0.36 * t * t; // accelerating fall
    }
    (:flat) private function signMotion(s) {
        if (s >= 36) { return s == 36 ? 9 : s == 37 ? -4 : 0; }
        if (s < 29) { return -36; }
        var t = (s - 28) / 7.0;
        return (-36 * (1.0 - t * t)).toNumber();
    }

    private function text(dc, x, y, font, str, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, str, CENTER);
    }

    // timers run only in high power mode (about 10 s after a glance)
    private function canAnimate() {
        if (_sleep) { return false; }
        if (System has :getDisplayMode) {
            return System.getDisplayMode() == System.DISPLAY_MODE_HIGH_POWER;
        }
        return true;
    }

    private function startAnimation(wipe) {
        stopAnimation();
        _wipe = wipe;
        _kind = null;
        _wantFill = true; // after the animation the bar fills again
        _step = 0;
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 70, true);
    }

    private function stopAnimation() {
        if (_timer != null) { _timer.stop(); _timer = null; }
        _step = -1;
        _glint = -1;
        _idle = false;
        _grow = -1;
        _fill = -1;
    }

    private function startFill() {
        stopAnimation();
        _wantFill = false;
        _fill = 0;
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 60, true);
    }

    // 0..1, slows down at the end like a brush
    private function fillLevel() {
        if (_fill < 0) { return _wantFill && _grow >= 0 ? 0.0 : 1.0; }
        var r = 1.0 - _fill / 30.0;
        return 1.0 - r * r;
    }

    private function startGrow() {
        var ids = ["S", "M", "E"];
        var from = {};
        for (var i = 0; i < 3; i++) {
            var lv = Levels.level(ids[i]);
            var shown = Levels.read("shown" + ids[i]); // level + 1, 0 = never
            if (shown == lv + 1) { continue; }
            Levels.save("shown" + ids[i], lv + 1);
            if (shown > 0 && lv + 1 > shown) { from.put(ids[i], shown - 1); }
        }
        if (from.size() == 0) { return; }
        stopAnimation(); // e.g. Master shine, resumes after painting
        _growFrom = from;
        _grow = 0;
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 70, true);
    }

    function onTick() as Void {
        if (_step >= 0) {
            _step++;
            if (_step >= _wipe + (_kind == null ? 40 : _kind.equals("L") ? 72 : 58)) { stopAnimation(); }
        } else if (_grow >= 0) {
            _grow++;
            if (_grow > 40) { stopAnimation(); }
        } else if (_fill >= 0) {
            _fill++;
            if (_fill >= 30) { stopAnimation(); }
        } else {
            _frame++;
            var shining = false;
            if (_glint >= 0) {
                _glint++; // the shine lasts while the screen is active
                shining = _glint % 46 <= 16;
            }
            // icons move every second tick; otherwise no redraw (battery)
            if (!shining && !(_live && _frame % 2 == 0)) { return; }
        }
        WatchUi.requestUpdate();
    }

    // frames: 0-23 painting, 24-28 pause, 29-35 falling, 36-39 impact
    private function drawAnimation(dc) {
        if (_dot == null) { _dot = WatchUi.loadResource(Rez.Drawables.Dot); }
        var s = _step - _wipe;
        if (s < 0) {
            var old = _night ? DAY_PAPER : Graphics.COLOR_BLACK;
            dc.setColor(old, old);
            dc.clear();
            dc.setColor(_paper, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(231, 197, (_step + 1) * 340 / _wipe);
        }
        dc.drawBitmap(128, 92, _dot); // the dot is always in the same place
        if (s < 0) { return; }
        if (_kind != null) {
            Events.draw(dc, _kind, s, _bg);
            return;
        }

        var k = signMotion(s);

        if (s >= 24) { // whole sign: the real bitmap, pause and fall
            Garden.kanji(dc, k, [119, 54, 335, 346], _ink);
        } else {
            for (var i = 0; i < STROKES.size(); i++) {
                var done = (s - i * 3 + 1) / 3.0;
                if (done <= 0) { break; }
                if (done > 1) { done = 1.0; }
                var p = STROKES[i];
                var right = p[4] == 1;
                Garden.kanji(dc, k, [p[0], p[1], right ? p[0] + (p[2] - p[0]) * done : p[2],
                                     right ? p[3] : p[1] + (p[3] - p[1]) * done], _ink);
            }
        }
        if (Garden.master()) { Garden.petals(dc, s); }
    }

    function toggle() {
        _levels = !_levels;
        Levels.check();
        stopAnimation();
        _wantFill = true;
        WatchUi.requestUpdate();
    }

    // after settings change
    function refresh() {
        stopAnimation();
        _night = null;
        _levels = false;
        _wantFill = true;
    }

    // return from the settings menu
    function onShow() { refresh(); }

    function onHide() { stopAnimation(); }
    function onEnterSleep() { _sleep = true; _levels = false; stopAnimation(); WatchUi.requestUpdate(); }
    function onExitSleep() { _sleep = false; _wantFill = true; WatchUi.requestUpdate(); }
}
