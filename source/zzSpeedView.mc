import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Application;

class zzSpeedView extends WatchUi.DataField {
    // 상수 선언
    enum { _edge1050, _edge1040, _edge840, _edgeexplore2 }
    enum { _singleField, _doubleField, _quadrupleField }
    enum { _speedMov, _speedAbs, _speedMax, _speedLap, _none }
    enum { _colorDefault, _colorRed, _colorOrange, _colorYellow, _colorYellowOrange, _colorGreen, _colorBlue, _colorPurple, _colorPink, _colorPinkRed, _colorGray }

    // 설정 및 캐싱 변수
    private var _threshold = 0, _speedFormat = "%.1f", _subFormat = "%.1f";
    private var _backgroundColor = Graphics.COLOR_WHITE, _textColor = Graphics.COLOR_BLACK;
    // 기기 야간 모드. 배경이 투명일 때 주야를 가리는 데 쓴다 (API 4.1.2 이상에서만 값이 있다)
    private var _nightMode = false;
    
    hidden var dSpeedValue = 0.0f, dSpeedSubValue = 0.0f;
    hidden var metric = true, gEdgeModel = _edge1040, gFieldMode = _singleField;
    hidden var gColorHigh = _colorDefault, gColorLow = _colorDefault;
    hidden var dataMode = _speedMov, showTwoDecimal = false, titleValue = "";
    hidden var vMin = 0.0f, vMax = 0.0f;

    // [버그수정] 랩 계산 변수 - 델타 방식
    private var _lapCount            = 0;
    private var _lapDistSum          = 0.0f;
    private var _lapTimeSum          = 0.0f;
    private var _lastLapAvg          = 0.0f;
    private var _prevElapsedTime     = 0.0f;
    private var _prevElapsedDistance = 0.0f;

    function initialize() {
        DataField.initialize();
        init_variables();
    }

    // 설정값 로드 및 초기화 (onUpdate 부하 감소)
    function init_variables() {
        // 설정값이 없거나 범위를 벗어나도 터지지 않게 읽는다
        dataMode = numProp("dataMode", _speedAbs, 4);
        showTwoDecimal = boolProp("showTwoDecimal", false);
        _threshold = numProp("threshold", 5, 100);
        gColorHigh = numProp("colorHigh", _colorPinkRed, 10);
        gColorLow = numProp("colorLow", _colorGreen, 10);

        _speedFormat = showTwoDecimal ? "%.2f" : "%.1f";
        _subFormat = showTwoDecimal ? "%.2f" : "%.1f";
        // 속도는 거리 단위를 따라간다 (예전에는 고도 단위를 보고 있었다)
        metric = (System.getDeviceSettings().distanceUnits == System.UNIT_METRIC);
        
        var speedTitle = WatchUi.loadResource(Rez.Strings.speed_title);
        var subTitleRes = null;

        switch (dataMode) {
            case _speedMov: subTitleRes = Rez.Strings.speedMov_title; break;
            case _speedAbs: subTitleRes = Rez.Strings.speedAbs_title; break;
            case _speedMax: subTitleRes = Rez.Strings.speedMax_title; break;
            case _speedLap: subTitleRes = Rez.Strings.speedLap_title; break;
        }

        titleValue = (subTitleRes != null) ? speedTitle + "/" + WatchUi.loadResource(subTitleRes) : speedTitle;
        dSpeedValue = 0.0f; dSpeedSubValue = 0.0f;
        vMin = 0.0f; vMax = 0.0f;
        _readNightMode();
        _resetLap();
    }

    private function numProp(key as String, def as Number, max as Number) as Number {
        var v = Application.Properties.getValue(key);
        if (v == null) { return def; }
        var n = v.toNumber();
        if (n == null || n < 0 || n > max) { return def; }
        return n;
    }

    private function boolProp(key as String, def as Boolean) as Boolean {
        var v = Application.Properties.getValue(key);
        if (v == null) { return def; }
        return (v == true);
    }

    // [버그수정] 랩 상태 초기화
    private function _resetLap() as Void {
        _lapCount            = 0;
        _lapDistSum          = 0.0f;
        _lapTimeSum          = 0.0f;
        _lastLapAvg          = 0.0f;
        _prevElapsedTime     = 0.0f;
        _prevElapsedDistance = 0.0f;
        dSpeedSubValue       = 0.0f;
    }

    // 활동 데이터 연산
    function compute(info as Activity.Info) as Void {
        var rawSpeed = (info has :currentSpeed && info.currentSpeed != null) ? info.currentSpeed : 0.0f;
        dSpeedValue = metric ? rawSpeed * 3.6f : rawSpeed * 2.23694f;

        switch (dataMode) {
            case _speedMov:
                if (info has :averageSpeed && info.averageSpeed != null && info.averageSpeed > 0) {
                    dSpeedSubValue = metric ? info.averageSpeed * 3.6f : info.averageSpeed * 2.23694f;
                } else {
                    dSpeedSubValue = 0.0f;
                }
                break;
            case _speedAbs:
                var et = (info has :elapsedTime && info.elapsedTime != null) ? info.elapsedTime / 1000.0f : 0.0f;
                var ed = (info has :elapsedDistance && info.elapsedDistance != null) ? info.elapsedDistance : 0.0f;
                dSpeedSubValue = (et > 0) ? (metric ? (ed / et) * 3.6f : (ed / et) * 2.23694f) : 0.0f;
                break;
            case _speedMax:
                if (info has :maxSpeed && info.maxSpeed != null) { dSpeedSubValue = metric ? info.maxSpeed * 3.6f : info.maxSpeed * 2.23694f; }
                break;
            case _speedLap:
                // 현재 랩 안에서만 거리/시간을 더한다.
                // 경과시간(elapsedTime)은 멈춘 시간까지 들어가 가민 랩 평균과 달라진다.
                // 타이머 시간(timerTime)을 쓰면 일시정지·자동정지 구간이 빠진다
                var curTime = (info has :timerTime && info.timerTime != null)
                              ? info.timerTime / 1000.0f : 0.0f;
                var curDist = (info has :elapsedDistance && info.elapsedDistance != null)
                              ? info.elapsedDistance : 0.0f;
                var dt = curTime - _prevElapsedTime;
                var dd = curDist - _prevElapsedDistance;
                if (dt > 0.0f) {
                    _lapTimeSum += dt;
                    _lapDistSum += dd;
                }
                _prevElapsedTime     = curTime;
                _prevElapsedDistance = curDist;
                dSpeedSubValue = (_lapTimeSum > 0.0f)
                    ? (metric ? (_lapDistSum / _lapTimeSum) * 3.6f
                              : (_lapDistSum / _lapTimeSum) * 2.23694f)
                    : _lastLapAvg;
                break;
        }

        var control = dSpeedSubValue * (_threshold / 100.0f);
        vMin = dSpeedSubValue - control;
        vMax = dSpeedSubValue + control;
    }

    // 기기 야간 모드 읽기 (없는 기기면 늘 주간으로 본다)
    private function _readNightMode() as Void {
        var ds = System.getDeviceSettings();
        _nightMode = (ds has :isNightModeEnabled) ? (ds.isNightModeEnabled == true) : false;
    }

    function onUpdate(dc as Dc) as Void {
        var sysBg = getBackgroundColor();
        // 기기가 "투명"이라고 알려줄 때가 있다. 그때는 배경색으로 주야를 알 수 없으니
        // 기기 야간 모드를 본다 (전에는 무조건 밤으로 봐서 낮에도 검게 칠했다)
        var sysClear = (sysBg == Graphics.COLOR_TRANSPARENT);
        if (sysClear) { _readNightMode(); }
        var bgIsBlack = (sysBg == Graphics.COLOR_BLACK) || (sysClear && _nightMode);
        // 1050 / 1060 은 기본 데이터 필드의 어두운 배경이 순검정이 아니다.
        // 밝은 쪽은 순흰색·검정 글씨가 맞다 (1050 사용자가 회색으로 보인다고 알려옴)
        var soft = (gEdgeModel == _edge1050);
        _backgroundColor = bgIsBlack ? (soft ? 0x17181D : Graphics.COLOR_BLACK)
                                     : Graphics.COLOR_WHITE;
        _textColor = bgIsBlack ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;

        var mainColor = getColor(_colorDefault, bgIsBlack);
        if (gColorHigh != _colorDefault || gColorLow != _colorDefault) {
            if (dSpeedValue > vMax) { 
                mainColor = getColor(gColorHigh, bgIsBlack); 
            } else if (dSpeedValue < vMin) { 
                mainColor = getColor(gColorLow, bgIsBlack); 
            }
        }
        if (!bgIsBlack && mainColor == Graphics.COLOR_BLACK) { mainColor = _textColor; }

        var bgObj = View.findDrawableById("Background");
        if (bgObj != null && bgObj has :setColor) { (bgObj as Background).setColor(_backgroundColor); }

        var mainDataText = View.findDrawableById("mainData") as Text;
        var subDataText  = View.findDrawableById("subData") as Text;
        var titleText    = View.findDrawableById("title") as Text;
        var mainUnitText = View.findDrawableById("mainUnit") as Text;
        var subUnitText  = View.findDrawableById("subUnit") as Text;
        var iconText     = View.findDrawableById("zzIcon") as Text;

        var mUnitStr = metric ? "K" : "M";
        var mSubUnitStr = metric ? "K" : "M";

        mainDataText.setColor(mainColor);
        mainDataText.setText(dSpeedValue.format(_speedFormat));
        mainUnitText.setColor(_textColor);
        mainUnitText.setText(mUnitStr);
        mainUnitText.setVisible(!showTwoDecimal);

        if (gFieldMode != _singleField) {
            titleText.setColor(_textColor);
            titleText.setText(titleValue);
            titleText.setVisible(true);
        } else {
            mSubUnitStr = metric ? "k" : "m";
            titleText.setVisible(false); 
        }

        if (dataMode != _none) {
            subDataText.setColor(_textColor);
            subDataText.setText(dSpeedSubValue.format(_subFormat));
            subUnitText.setColor(_textColor);
            subUnitText.setText(mSubUnitStr);
            subUnitText.setVisible(!showTwoDecimal);
        }

        iconText.setColor(bgIsBlack ? Graphics.COLOR_BLUE : Graphics.COLOR_DK_BLUE);
        iconText.setText("V");

        if (showTwoDecimal) {
            mainDataText.locX = (gFieldMode == _singleField) ? dc.getWidth() * 0.94 : dc.getWidth() * 0.48;
            subDataText.locX = dc.getWidth() * 0.94;
        }

        View.onUpdate(dc);
    }

    // [버그수정] 랩 이벤트 - 직전 랩 평균 저장 후 누적값 리셋
    function onTimerLap() {
        _lastLapAvg  = dSpeedSubValue;
        _lapCount++;
        _lapDistSum  = 0.0f;
        _lapTimeSum  = 0.0f;
    }

    function onTimerReset() { init_variables(); }

    function getColor(val, isNight) as Graphics.ColorValue {
        var c = Graphics;
        switch(val) {
            case _colorRed:          return isNight ? c.COLOR_RED : c.COLOR_DK_RED;
            case _colorOrange:       return c.COLOR_ORANGE;
            case _colorYellow:       return c.COLOR_YELLOW;
            case _colorYellowOrange: return isNight ? c.COLOR_YELLOW : c.COLOR_ORANGE;
            case _colorGreen:        return isNight ? c.COLOR_GREEN : c.COLOR_DK_GREEN;
            case _colorBlue:         return isNight ? c.COLOR_BLUE : c.COLOR_DK_BLUE;
            case _colorPurple:       return c.COLOR_PURPLE;
            case _colorPink:         return c.COLOR_PINK;
            case _colorPinkRed:      return isNight ? c.COLOR_PINK : c.COLOR_DK_RED;
            case _colorGray:         return isNight ? c.COLOR_LT_GRAY : c.COLOR_DK_GRAY;
            default:                 return isNight ? c.COLOR_WHITE : c.COLOR_BLACK;
        }
    }

    function onLayout(dc as Dc) as Void {
        getDeviceModels(dc.getWidth(), dc.getHeight());
        var layouts = Rez.Layouts;
        var layout = (gFieldMode == _singleField) ? layouts.singleLayout(dc) : (gFieldMode == _doubleField ? layouts.doubleLayout(dc) : layouts.quadrupleLayout(dc));
        View.setLayout(layout);
    }

    function getDeviceModels(width, height) as Void {
        if (width >= 480 || width == 239) { gEdgeModel = _edge1050; gFieldMode = (width == 239) ? _singleField : (height > 310 ? _quadrupleField : _doubleField); }
        else if (width == 282 || width == 140) { gEdgeModel = _edge1040; gFieldMode = (width == 140) ? _singleField : (height > 180 ? _quadrupleField : _doubleField); }
        else if (width == 246 || width == 122) { gEdgeModel = _edge840; gFieldMode = (width == 122) ? _singleField : (height > 120 ? _quadrupleField : _doubleField); }
        else if (width == 240 || width == 119) { gEdgeModel = _edgeexplore2; gFieldMode = (width == 119) ? _singleField : (height > 150 ? _quadrupleField : _doubleField); }
        else { gEdgeModel = _edge1040; gFieldMode = _singleField; }
    }
}
