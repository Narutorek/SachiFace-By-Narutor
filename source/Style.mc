import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// fonts and bitmaps are loaded once, when needed
module Style {
    var cache as Dictionary = {};

    function res(id) {
        if (!cache.hasKey(id)) { cache.put(id, WatchUi.loadResource(id)); }
        return cache[id];
    }
    // text in the watch language
    function txt(id) { return res(id) as String; }
    // smaller font when the text does not fit in max pixels
    function fit(dc, str, max, font, smaller) {
        return dc.getTextWidthInPixels(str, font) > max ? smaller : font;
    }

    function time() { return res(Rez.Fonts.FTime); }
    function big() { return res(Rez.Fonts.FBig); }
    function mid() { return res(Rez.Fonts.FMid); }
    function small() { return res(Rez.Fonts.FSmall); }

    // brush stroke along an arc. Angles as in drawArc, sweep > 0 = counter-
    // clockwise. The shape depends on the distance in pixels, so nothing jumps;
    // tip = true: tapered, rounded tip
    function stroke(dc, cx, cy, r, from, sweep, w, color, tip) {
        var dir = sweep < 0 ? -1 : 1;
        var len = sweep * dir * r * 0.0174533;
        if (len < 1) { return; }
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var perPx = dir / r.toFloat(); // radians per pixel
        var start = from * 0.0174533;
        var d = 0.0;
        while (true) {
            var a = start + d * perPx;
            var rad = w * 0.5 * (1.0 + 0.07 * Math.sin(d * 0.045) + 0.04 * Math.sin(d * 0.13));
            if (d < 14) { rad = rad * (0.72 + d * 0.02); } // brush touching the paper
            var tail = len - d;
            if (tip && tail < 40) { rad = rad * (0.3 + 0.7 * Math.sqrt(tail / 40.0)); }
            dc.fillCircle(cx + r * Math.cos(a), cy - r * Math.sin(a), rad);
            if (d >= len) { break; }
            d += w * 0.22; // fewer circles for a large ring (watchdog)
            if (d > len) { d = len; }
        }
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }

    function weather(kind, night) {
        var ids = {"sun" => [Rez.Drawables.Wsund, Rez.Drawables.Wsunn],
                   "moon" => [Rez.Drawables.Wmoond, Rez.Drawables.Wmoonn],
                   "partly" => [Rez.Drawables.Wpartlyd, Rez.Drawables.Wpartlyn],
                   "partlyn" => [Rez.Drawables.Wpartlynd, Rez.Drawables.Wpartlynn],
                   "cloud" => [Rez.Drawables.Wcloudd, Rez.Drawables.Wcloudn],
                   "rain" => [Rez.Drawables.Wraind, Rez.Drawables.Wrainn],
                   "snow" => [Rez.Drawables.Wsnowd, Rez.Drawables.Wsnown],
                   "storm" => [Rez.Drawables.Wstormd, Rez.Drawables.Wstormn],
                   "fog" => [Rez.Drawables.Wfogd, Rez.Drawables.Wfogn]};
        var pair = (ids as Dictionary<String, Array>)[kind] as Array;
        return res(pair[night ? 1 : 0]);
    }
}
