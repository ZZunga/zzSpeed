import Toybox.Graphics;
import Toybox.WatchUi;

class Background extends WatchUi.Drawable {

    // 1. 타입을 명시하고 초기값(예: COLOR_WHITE)을 직접 할당하여 미초기화 방지
    private var mColor as ColorValue = Graphics.COLOR_WHITE;

    function initialize() {
        var dictionary = {
            :identifier => "Background"
        };
        Drawable.initialize(dictionary);

        // 2. 'self has :getBackgroundColor' 대신 'System'의 메서드임을 명확히 하거나
        // 보통 DataField 내의 Drawable은 배경색을 직접 가져오기보다 
        // 외부(View)에서 setColor()를 통해 지정받는 것이 에러 예방에 좋습니다.
        if (WatchUi has :getBackgroundColor) {
            mColor = WatchUi.getBackgroundColor();
        }
    }

    function setColor(color as ColorValue) as Void {
        mColor = color;
    }

    function draw(dc as Dc) as Void {
        // clear()를 사용하기 위해 배경색 설정
        dc.setColor(Graphics.COLOR_TRANSPARENT, mColor);
        dc.clear();
    }
}