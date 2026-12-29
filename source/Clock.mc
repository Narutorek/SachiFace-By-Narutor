import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// CLOCK STYLES ("timeStyle" setting). New style: add a number in draw().
module Clock {
    const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

    function hours() {
        var h = System.getClockTime().hour;
        var format = Settings.get("hourFormat");
        var twelve = format == 1 || (format == 2 && !System.getDeviceSettings().is24Hour);
        if (!twelve) { return h.format("%02d"); }
        h = h % 12;
        return (h == 0 ? 12 : h).toString();
    }

    function text() {
        return hours() + ":" + System.getClockTime().min.format("%02d");
    }

    function font() {
        var style = Settings.get("timeStyle");
        if (style == 1) { return Style.res(Rez.Fonts.FTimeLight); }
        if (style == 2) { return Style.res(Rez.Fonts.FTimeHeavy); }
        return Style.time();
    }

    function draw(dc, x, y, ink, paper) {
        var style = Settings.get("timeStyle");
        var str = text();
        var f = font();
        var half = dc.getTextWidthInPixels(str, f) / 2;
        if (style == 3) { // red seal with light digits
            var w = half * 2 + 36;
            dc.setColor(0xC41E1E, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x - w / 2, y - 29, w, 66, 12);
            dc.setPenWidth(2);
            dc.setColor(0xF7F2E8, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(x - w / 2 + 5, y - 24, w - 10, 56, 8);
            dc.drawText(x, y, f, str, CENTER);
            half = w / 2;
        } else {
            outlined(dc, x, y, f, str, ink, paper);
            if (style == 4) { // red hours (drawn over the same spot)
                var left = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
                dc.setColor(0xC41E1E, Graphics.COLOR_TRANSPARENT);
                dc.drawText(x - half, y, f, hours(), left);
            }
        }
        // AM / PM for the 12h format
        var format = Settings.get("hourFormat");
        if (format == 1 || (format == 2 && !System.getDeviceSettings().is24Hour)) {
            outlined(dc, x + half + 20, y + 10, Style.small(),
                     System.getClockTime().hour < 12 ? "AM" : "PM", ink, paper);
        }
    }

    // outline in the paper colour so digits don't get lost on the background
    function outlined(dc, x, y, f, str, ink, paper) {
        dc.setColor(paper, Graphics.COLOR_TRANSPARENT);
        // 2 px step: with a sparser one the background showed through thin strokes (e.g. "1")
        for (var i = -4; i <= 4; i += 2) {
            for (var j = -4; j <= 4; j += 2) {
                if (i * i + j * j < 32) { dc.drawText(x + i, y + j, f, str, CENTER); } // corners skipped
            }
        }
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, f, str, CENTER);
    }
}
