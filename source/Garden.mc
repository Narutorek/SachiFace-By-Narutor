import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Ink garden: heart = branch, bolt = mountain, eye = lanterns
module Garden {
    var goldBmp = null;
    var shineBmp = null;
    const PETALS = [[80,170],[345,110],[390,290],[140,385],[300,70],[45,240],[355,385],[180,60]];

    // Master: LVL 4 three times and at least 2 of 3 parts in every ring
    function master() {
        var ids = ["S", "M", "E"];
        for (var i = 0; i < 3; i++) {
            if (Levels.level(ids[i]) < 4) { return false; }
            if (Settings.get("level" + ids[i]) < 0 && Levels.read("pr" + ids[i]) < 2) { return false; }
        }
        return true;
    }

    // gold only after the level up has been "shown" (shown = level + 1)
    function isGold(id) {
        return Settings.get("gold") && Levels.level(id) >= 4 && Levels.read("shown" + id) == 5;
    }

    // parts of the sign turn gold at LVL 4: top = heart, middle = bolt, bottom = eye
    // a new part is painted stroke by stroke (p: 0..1)
    function gold(dc, from, p, strokes) {
        var parts = [["S", 54, 118], ["M", 118, 198], ["E", 198, 346]] as Array<Array>;
        for (var i = 0; i < 3; i++) {
            var id = parts[i][0] as String;
            if (!isGold(id)) { continue; }
            if (goldBmp == null) { goldBmp = WatchUi.loadResource(Rez.Drawables.Gold); }
            var top = parts[i][1] as Number;
            var bottom = parts[i][2] as Number;
            if (from == null || !(from as Dictionary).hasKey(id)) {
                dc.setClip(119, top, 216, bottom - top);
                dc.drawBitmap(119, 54, goldBmp);
                continue;
            }
            var list = [];
            var all = strokes as Array<Array<Number> >;
            for (var j = 0; j < all.size(); j++) {
                if (all[j][1] < bottom && all[j][3] > top) { list.add(all[j]); }
            }
            var done = p * list.size();
            for (var j = 0; j < list.size() && done > j; j++) {
                var s = list[j] as Array<Number>;
                var part = done - j > 1 ? 1.0 : done - j;
                var y1 = s[1] > top ? s[1] : top;
                var y2 = s[3] < bottom ? s[3] : bottom;
                var w = s[2] - s[0];
                var h = y2 - y1;
                if (s[4] == 1) { w = (w * part).toNumber(); } else { h = (h * part).toNumber(); }
                dc.setClip(s[0], y1, w + 1, h + 1);
                dc.drawBitmap(119, 54, goldBmp);
            }
        }
        dc.clearClip();
    }

    // shine along the edges of the sign, alternately from left and right
    // 92-frame cycle: 0-15 from left, pause, 46-61 from right, pause
    function shine(dc, frame) {
        var f = frame % 92;
        var fromRight = f >= 46;
        if (fromRight) { f -= 46; }
        if (f >= 16) { return; }
        if (shineBmp == null) { shineBmp = WatchUi.loadResource(Rez.Drawables.Shine); }
        var x = fromRight ? 335 - f * 16 : 89 + f * 16;
        dc.setClip(x, 54, 32, 292);
        dc.drawBitmap(119, 54, shineBmp);
        dc.clearClip();
    }

    function petals(dc, drop) {
        dc.setColor(0xF2BCC9, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < PETALS.size(); i++) {
            var y = (PETALS[i][1] + drop * (5 + i % 3)) % 454;
            dc.fillEllipse(PETALS[i][0], y, 6, 3);
        }
    }

    // [day, night, x, y, width, height] for levels 1-4
    const LAYERS as Dictionary<String, Array> = {
        "M" => [[Rez.Drawables.GM1d, Rez.Drawables.GM1n, 0, 296, 286, 158],
                [Rez.Drawables.GM2d, Rez.Drawables.GM2n, 0, 296, 286, 158],
                [Rez.Drawables.GM3d, Rez.Drawables.GM3n, 0, 296, 454, 158],
                [Rez.Drawables.GM4d, Rez.Drawables.GM4n, 0, 296, 454, 158]],
        "S" => [[Rez.Drawables.GS1d, Rez.Drawables.GS1n, 320, 286, 134, 70],
                [Rez.Drawables.GS2d, Rez.Drawables.GS2n, 313, 282, 141, 78],
                [Rez.Drawables.GS3d, Rez.Drawables.GS3n, 314, 276, 140, 85],
                [Rez.Drawables.GS4d, Rez.Drawables.GS4n, 279, 275, 175, 104]],
        "E" => [[Rez.Drawables.GE1d, Rez.Drawables.GE1n, 71, 0, 35, 144],
                [Rez.Drawables.GE2d, Rez.Drawables.GE2n, 61, 0, 51, 155],
                [Rez.Drawables.GE3d, Rez.Drawables.GE3n, 35, 0, 102, 155],
                [Rez.Drawables.GE4d, Rez.Drawables.GE4n, 35, 0, 126, 155]]
    };
    var bmps as Dictionary = {}; // only the layers in use

    function key(id, lv, night) {
        return id + lv + (night ? "n" : "d");
    }

    function info(id, lv) as Array {
        var set = LAYERS[id] as Array;
        return set[lv - 1] as Array;
    }

    function layer(dc, id, lv, night) {
        var l = info(id, lv);
        var k = key(id, lv, night);
        if (!bmps.hasKey(k)) { bmps.put(k, WatchUi.loadResource(l[night ? 1 : 0])); }
        dc.drawBitmap(l[2], l[3], bmps[k]);
    }

    // releases layers that are no longer drawn
    function prune(night, from) {
        var keep = [];
        var ids = ["M", "S", "E"];
        for (var i = 0; i < 3; i++) {
            keep.add(key(ids[i], Levels.level(ids[i]), night));
            if (from != null && (from as Dictionary).hasKey(ids[i])) {
                keep.add(key(ids[i], (from as Dictionary)[ids[i]], night));
            }
        }
        var old = bmps.keys() as Array<String>;
        for (var i = 0; i < old.size(); i++) {
            if (keep.indexOf(old[i]) < 0) { bmps.remove(old[i]); }
        }
    }

    // from = previous levels of the categories being painted in (p: 0..1)
    function draw(dc, night, from, p) {
        prune(night, from);
        var ids = ["M", "S", "E"];
        for (var i = 0; i < 3; i++) {
            var id = ids[i];
            var lv = Levels.level(id);
            if (lv < 1) { continue; }
            if (from == null || !(from as Dictionary).hasKey(id)) {
                layer(dc, id, lv, night);
                continue;
            }
            var before = (from as Dictionary)[id] as Number;
            if (before > 0) { layer(dc, id, before, night); }
            var l = info(id, lv);
            if (id.equals("M")) {        // from the left
                dc.setClip(l[2], l[3], (l[4] * p).toNumber() + 1, l[5]);
            } else if (id.equals("S")) { // from the right
                var w = (l[4] * p).toNumber() + 1;
                dc.setClip(l[2] + l[4] - w, l[3], w, l[5]);
            } else {                     // from the top
                dc.setClip(l[2], l[3], l[4], (l[5] * p).toNumber() + 1);
            }
            layer(dc, id, lv, night);
            dc.clearClip();
        }
    }

    var inkBmp = null;

    // sign scaled by k (around the centre), clipped to the box [x1,y1,x2,y2]
    (:zoom)
    function kanji(dc, k, box as Array<Numeric>, ink) {
        if (inkBmp == null) { inkBmp = WatchUi.loadResource(Rez.Drawables.Ink); }
        var t = new Graphics.AffineTransform();
        t.scale(k, k);
        var x = 227 + (119 - 227) * k;
        var y = 200 + (54 - 200) * k;
        clipScaled(dc, k, box);
        dc.drawBitmap2(x, y, inkBmp, {:transform => t, :tintColor => ink,
                                      :filterMode => Graphics.FILTER_MODE_BILINEAR});
        // golden parts already during the animation, no jump at the end
        var parts = [["S", 54, 118], ["M", 118, 198], ["E", 198, 346]] as Array<Array>;
        for (var i = 0; i < 3; i++) {
            var top = box[1] > parts[i][1] ? box[1] : parts[i][1];
            var bottom = box[3] < parts[i][2] ? box[3] : parts[i][2];
            if (bottom <= top || !isGold(parts[i][0] as String)) { continue; }
            if (goldBmp == null) { goldBmp = WatchUi.loadResource(Rez.Drawables.Gold); }
            clipScaled(dc, k, [box[0], top, box[2], bottom]);
            dc.drawBitmap2(x, y, goldBmp, {:transform => t,
                                           :filterMode => Graphics.FILTER_MODE_BILINEAR});
        }
        dc.clearClip();
    }

    (:zoom)
    function clipScaled(dc, k, b as Array<Numeric>) {
        dc.setClip((227 + (b[0] - 227) * k).toNumber(), (200 + (b[1] - 200) * k).toNumber(),
                   ((b[2] - b[0]) * k).toNumber() + 1, ((b[3] - b[1]) * k).toNumber() + 1);
    }

    // sign shifted by dy, clipped to the box [x1,y1,x2,y2]
    (:flat)
    function kanji(dc, dy, box as Array<Numeric>, ink) {
        var night = ink == Graphics.COLOR_WHITE;
        dc.setClip(box[0], box[1] + dy, box[2] - box[0], box[3] - box[1]);
        dc.drawBitmap(119, 54 + dy, Style.res(night ? Rez.Drawables.InkNight : Rez.Drawables.Ink));
        // golden parts already during the animation, no jump at the end
        var parts = [["S", 54, 118], ["M", 118, 198], ["E", 198, 346]] as Array<Array>;
        for (var i = 0; i < 3; i++) {
            var top = box[1] > parts[i][1] ? box[1] : parts[i][1];
            var bottom = box[3] < parts[i][2] ? box[3] : parts[i][2];
            if (bottom <= top || !isGold(parts[i][0] as String)) { continue; }
            if (goldBmp == null) { goldBmp = WatchUi.loadResource(Rez.Drawables.Gold); }
            dc.setClip(box[0], top + dy, box[2] - box[0], bottom - top);
            dc.drawBitmap(119, 54 + dy, goldBmp);
        }
        dc.clearClip();
    }
}
