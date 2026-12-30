import Toybox.Graphics;
import Toybox.WatchUi;

// Levels screen, opened from the settings menu (vivoactive 4 has no
// touch on watch faces). Back button closes it.
class LevelsView extends WatchUi.View {
    private var _canvas = new Canvas();

    function initialize() { View.initialize(); }

    function onUpdate(screen) {
        var dc = _canvas.set(screen);
        var night = Settings.isNight();
        var paper = night ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE;
        var ink = night ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        dc.setColor(paper, paper);
        dc.clear();
        dc.drawBitmap(0, 0, Style.res(night ? Rez.Drawables.PaperNight : Rez.Drawables.Paper));
        Levels.summary(dc, ink, paper, Style.small());
    }
}
