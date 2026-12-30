import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// The whole face is drawn in 454 x 454 coordinates (the Venu 4 layout).
// This wrapper scales them to the real screen (260 x 260 on vivoactive 4).
// Bitmaps in resources are already scaled; only their position is converted.
class Canvas {
    private var _dc = null;
    private var _s = 1.0;

    function set(dc) {
        _dc = dc;
        _s = dc.getWidth() / 454.0;
        return self;
    }
    private function p(v) { return Math.round(v * _s).toNumber(); }
    private function len(v) {
        var n = p(v);
        return n < 1 ? 1 : n;
    }

    // size in the 454 space
    function units(px) { return px / _s; }
    function getWidth() { return 454; }
    function getTextWidthInPixels(text, font) { return (_dc.getTextWidthInPixels(text, font) / _s).toNumber(); }

    function setColor(fg, bg) { _dc.setColor(color(fg), color(bg)); }

    (:modern) private function color(c) { return c; }
    // 64 colour screens: hand-picked replacements, the hardware rounding looks worse
    (:legacy) private function color(c) {
        var map = {0xD8D0C0 => 0xAAAAAA, 0x807868 => 0x555555, 0xF7F2E8 => 0xFFFFFF, 0xC41E1E => 0xAA0000, 0xD4A030 => 0xFFAA00, 0x161412 => 0x000000, 0xEEEAE0 => 0xFFFFFF, 0x333333 => 0x555555, 0x3A3A3A => 0x555555, 0xB8506E => 0xAA0055, 0x2F8F83 => 0x00AA55, 0x7A5A96 => 0x5500AA, 0x3A5A8C => 0x0055AA, 0x1C1A18 => 0x000000, 0x8E1B16 => 0x550000, 0xF3D9A0 => 0xFFFFAA, 0xC9A04A => 0xFFAA00, 0xF07820 => 0xFF5500, 0xFFD060 => 0xFFFF55, 0xFFB040 => 0xFFAA00, 0x243E66 => 0x000055, 0xF4F0E6 => 0xFFFFFF, 0xFFC850 => 0xFFAA00, 0x4C6490 => 0x5555AA, 0xF2BCC9 => 0xFFAAAA};
        return map.hasKey(c) ? map[c] : c;
    }
    (:zoom) function drawBitmap2(x, y, bmp, options) { _dc.drawBitmap2(p(x), p(y), bmp, options); }
    function clear() { _dc.clear(); }
    function setPenWidth(w) { _dc.setPenWidth(len(w)); }
    function setAntiAlias(on) {
        if (_dc has :setAntiAlias) { _dc.setAntiAlias(on); }
    }
    function setClip(x, y, w, h) {
        var x0 = Math.floor(x * _s).toNumber();
        var y0 = Math.floor(y * _s).toNumber();
        _dc.setClip(x0, y0, Math.ceil((x + w) * _s).toNumber() - x0, Math.ceil((y + h) * _s).toNumber() - y0);
    }
    function clearClip() { _dc.clearClip(); }
    function drawBitmap(x, y, bmp) { _dc.drawBitmap(p(x), p(y), bmp); }
    function drawText(x, y, font, text, just) { _dc.drawText(p(x), p(y), font, text, just); }
    function drawLine(x1, y1, x2, y2) { _dc.drawLine(p(x1), p(y1), p(x2), p(y2)); }
    function drawArc(x, y, r, dir, from, to) { _dc.drawArc(p(x), p(y), len(r), dir, from, to); }
    function fillCircle(x, y, r) { _dc.fillCircle(p(x), p(y), len(r)); }
    function fillEllipse(x, y, a, b) { _dc.fillEllipse(p(x), p(y), len(a), len(b)); }
    function fillRectangle(x, y, w, h) { _dc.fillRectangle(p(x), p(y), len(w), len(h)); }
    function fillRoundedRectangle(x, y, w, h, r) { _dc.fillRoundedRectangle(p(x), p(y), len(w), len(h), len(r)); }
    function drawRoundedRectangle(x, y, w, h, r) { _dc.drawRoundedRectangle(p(x), p(y), len(w), len(h), len(r)); }
    function fillPolygon(pts) {
        var out = new [pts.size()];
        for (var i = 0; i < pts.size(); i++) { out[i] = [p(pts[i][0]), p(pts[i][1])]; }
        _dc.fillPolygon(out);
    }
}
