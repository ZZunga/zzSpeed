import Toybox.Graphics;
import Toybox.WatchUi;

class Background extends WatchUi.Drawable {

    private var mColor as Graphics.ColorValue = Graphics.COLOR_WHITE;

    function initialize() {
        var dictionary = {
            :identifier => "Background"
        };
        Drawable.initialize(dictionary);
        // 배경색은 zzSpeedView에서 setColor()로 전달받으므로 여기서 조회 불필요
    }

    function setColor(color as Graphics.ColorValue) as Void {
        mColor = color;
    }

    function draw(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_TRANSPARENT, mColor);
        dc.clear();
    }
}
