import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// SIDE FIELD ICONS, drawn in code, about 34 x 34 px around (cx, cy).
// The light silhouette is filled with colour from the bottom as "level" grows (0..1).
// frame < 0 = still picture, frame >= 0 = animation frame.
module Icons {
    const RED = 0xC41E1E;
    const GOLD = 0xD4A030;

    // which fields move while the screen is awake
    function animates(type, d as Dictionary) {
        if (type == Data.HEART) { return true; }
        if (type == Data.NOTIFICATIONS) { return (d[:level] as Float) > 0; }
        if (type == Data.BATTERY) { return (d[:level] as Float) <= 0.2; }
        return d[:done] == true; // goal reached: flame, footprints, stairs, stopwatch
    }

    function draw(dc, type, cx, cy, level, done, frame, ink, paper) {
        // at most 9 arguments on older watches: night is told by the white ink
        var empty = ink == Graphics.COLOR_WHITE ? 0x3A3A3A : 0xD8D0C0;
        if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
        if (type == Data.HEART) {
            var beat = frame < 0 ? 1.0 : (frame % 12 < 2 ? 1.2 : (frame % 12 < 4 ? 1.08 : 1.0));
            heart(dc, cx, cy, beat, RED);
        } else if (type == Data.NOTIFICATIONS) {
            var dx = frame >= 0 && frame % 24 < 8 ? (frame % 2 == 0 ? 2 : -2) : 0;
            envelope(dc, cx + dx, cy, level > 0 ? RED : empty, paper);
        } else if (type == Data.BATTERY) {
            battery(dc, cx, cy, level, ink, frame >= 0 && frame % 8 < 4);
        } else if (type == Data.STRESS) {
            waves(dc, cx, cy, level, empty);
        } else if (type == Data.DISTANCE) {
            pin(dc, cx, cy, paper);
        } else {
            // empty silhouette first, then the coloured part clipped from the bottom
            shape(dc, type, cx, cy, frame, empty, empty);
            var h = (36 * (level > 1 ? 1.0 : level)).toNumber();
            if (h > 0) {
                dc.setClip(cx - 22, cy + 18 - h, 44, h);
                var second = RED;
                if (done && type == Data.STEPS && frame >= 0) { // walking: feet light up in turn
                    second = (frame / 3) % 2 == 0 ? GOLD : RED;
                    shape(dc, type, cx, cy, frame, second == RED ? GOLD : RED, second);
                } else {
                    shape(dc, type, cx, cy, frame, RED, second);
                }
                dc.clearClip();
            }
            if (type == Data.CALORIES || type == Data.ACTIVE_KCAL) { flameOutline(dc, cx, cy, frame); }
            if (type == Data.MINUTES) { hand(dc, cx, cy, done && frame >= 0 ? frame : 0, ink); }
            if (done) { celebrate(dc, type, cx, cy, frame); }
        }
        if (dc has :setAntiAlias) { dc.setAntiAlias(false); }
    }

    // c2 is used only by the second footprint
    function shape(dc, type, cx, cy, frame, c, c2) {
        dc.setColor(c, Graphics.COLOR_TRANSPARENT);
        if (type == Data.CALORIES || type == Data.ACTIVE_KCAL) {
            dc.fillPolygon(flamePoints(cx, cy, 1.0, frame));
        } else if (type == Data.STEPS) {
            dc.fillEllipse(cx - 8, cy + 2, 6, 9);
            dc.fillCircle(cx - 8, cy + 13, 4);
            dc.setColor(c2, Graphics.COLOR_TRANSPARENT);
            dc.fillEllipse(cx + 8, cy - 7, 6, 9);
            dc.fillCircle(cx + 8, cy + 4, 4);
        } else if (type == Data.FLOORS) {
            dc.fillRectangle(cx - 17, cy + 6, 11, 11);
            dc.fillRectangle(cx - 5, cy - 2, 11, 19);
            dc.fillRectangle(cx + 7, cy - 10, 11, 27);
        } else if (type == Data.MINUTES) {
            dc.fillCircle(cx, cy + 2, 15);
            dc.fillRectangle(cx - 3, cy - 18, 7, 5);
        } else if (type == Data.BODY_BATTERY) {
            dc.fillPolygon([[cx + 4, cy - 18], [cx - 11, cy + 3], [cx - 1, cy + 3],
                            [cx - 5, cy + 18], [cx + 11, cy - 4], [cx + 1, cy - 4]]);
        }
    }

    // tall flame with a side tongue; only the upper points flicker
    function flamePoints(cx, cy, k, frame) {
        var shape = [[3, -18], [5, -11], [10, -6], [13, 2], [12, 10], [6, 16], [-4, 17], [-11, 12], [-13, 4], [-11, -4], [-8, -9], [-6, -1], [-3, -5], [-3, -11]];
        var pts = [];
        for (var i = 0; i < shape.size(); i++) {
            var x = shape[i][0] * k;
            var y = shape[i][1] * k;
            if (frame >= 0 && y < -5) {
                x += 1.5 * Math.sin(frame * 0.8 + i);
                y += 2.0 * Math.sin(frame * 1.1 + i * 2);
            }
            pts.add([cx + x, cy + y]);
        }
        return pts;
    }

    // a red contour keeps the flame readable while it is only partly filled
    function flameOutline(dc, cx, cy, frame) {
        var pts = flamePoints(cx, cy, 1.0, frame);
        dc.setPenWidth(2);
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < pts.size(); i++) {
            var a = pts[i] as Array;
            var b = pts[(i + 1) % pts.size()] as Array;
            dc.drawLine(a[0], a[1], b[0], b[1]);
        }
    }

    function celebrate(dc, type, cx, cy, frame) {
        var f = frame < 0 ? 0 : frame;
        if (type == Data.CALORIES || type == Data.ACTIVE_KCAL) {
            dc.setColor(0xFFB040, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon(flamePoints(cx, cy + 7, 0.52, frame < 0 ? -1 : f + 3));
            dc.setColor(0xF07820, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < 3; i++) { // sparks
                var up = (f * 2 + i * 7) % 18;
                dc.fillCircle(cx - 16 + i * 16, cy - 2 - up, 2);
            }
        } else if (type == Data.FLOORS) { // bouncing arrow
            var y = cy - 12 + (f % 8 < 4 ? f % 4 : 3 - f % 4);
            dc.setColor(GOLD, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[cx - 10, y - 5], [cx - 17, y + 4], [cx - 3, y + 4]]);
        }
    }

    function hand(dc, cx, cy, frame, ink) {
        var a = 0.9 + frame * 0.45;
        dc.setPenWidth(3);
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(cx, cy + 2, cx + 10 * Math.sin(a), cy + 2 - 10 * Math.cos(a));
        dc.fillCircle(cx, cy + 2, 3);
    }

    function heart(dc, cx, cy, k, color) {
        var pts = [];
        for (var i = 0; i < 32; i++) {
            var t = i * Math.PI / 16;
            var s = Math.sin(t);
            var x = 16 * s * s * s;
            var y = 13 * Math.cos(t) - 5 * Math.cos(2 * t) - 2 * Math.cos(3 * t) - Math.cos(4 * t);
            pts.add([cx + x * k, cy - 2 - y * k]);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(pts);
    }

    function envelope(dc, cx, cy, color, paper) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(cx - 18, cy - 12, 36, 25, 3);
        dc.setPenWidth(3);
        dc.setColor(paper, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(cx - 17, cy - 11, cx, cy + 2);
        dc.drawLine(cx, cy + 2, cx + 17, cy - 11);
    }

    function battery(dc, cx, cy, level, ink, blinkOff) {
        dc.setPenWidth(2);
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(cx - 19, cy - 10, 35, 21, 3);
        dc.fillRectangle(cx + 17, cy - 4, 3, 9);
        if (blinkOff) { return; }
        dc.setColor(level <= 0.2 ? RED : ink, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(cx - 15, cy - 6, (27 * level).toNumber() + 1, 13);
    }

    // stress: one to three red waves
    function waves(dc, cx, cy, level, empty) {
        var lit = level <= 0 ? 0 : level <= 0.33 ? 1 : level <= 0.66 ? 2 : 3;
        dc.setPenWidth(4);
        for (var row = 0; row < 3; row++) {
            dc.setColor(row < lit ? RED : empty, Graphics.COLOR_TRANSPARENT);
            var y = cy + 11 - row * 11;
            for (var i = -16; i < 16; i += 4) {
                dc.drawLine(cx + i, y + 4 * Math.sin(i * 0.39), cx + i + 4, y + 4 * Math.sin((i + 4) * 0.39));
            }
        }
    }

    function pin(dc, cx, cy, paper) {
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy - 6, 12);
        dc.fillPolygon([[cx - 11, cy - 1], [cx + 11, cy - 1], [cx, cy + 17]]);
        dc.setColor(paper, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy - 6, 5);
    }
}
