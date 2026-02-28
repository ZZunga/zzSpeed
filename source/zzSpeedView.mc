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
    
    hidden var dSpeedValue = 0.0f, dSpeedSubValue = 0.0f;
    hidden var lapCount = 0, lastLapSpeed = 0.0f;
    hidden var metric = true, gEdgeModel = _edge1040, gFieldMode = _singleField;
    hidden var gColorHigh = _colorDefault, gColorLow = _colorDefault;
    hidden var dataMode = _speedMov, showTwoDecimal = false, titleValue = "";
    hidden var vMin = 0.0f, vMax = 0.0f;

    function initialize() {
        DataField.initialize();
        init_variables();
    }

    // 설정값 로드 및 초기화 (onUpdate 부하 감소)
    function init_variables() {
        dataMode = Application.Properties.getValue("dataMode");
        showTwoDecimal = Application.Properties.getValue("showTwoDecimal");
        _threshold = Application.Properties.getValue("threshold");
        _threshold = (_threshold == null) ? 0 : _threshold;
        gColorHigh = Application.Properties.getValue("colorHigh");
        gColorLow = Application.Properties.getValue("colorLow");

        _speedFormat = showTwoDecimal ? "%.2f" : "%.1f";
        _subFormat = showTwoDecimal ? "%.2f" : "%.1f";
        metric = (System.getDeviceSettings().elevationUnits == System.UNIT_METRIC);
        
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
        lapCount = 0; lastLapSpeed = 0.0f;
    }

    // 활동 데이터 연산
    function compute(info as Activity.Info) as Void {
        var rawSpeed = (info has :currentSpeed && info.currentSpeed != null) ? info.currentSpeed : 0.0f;
        dSpeedValue = metric ? rawSpeed * 3.6f : rawSpeed * 2.23694f;

        switch (dataMode) {
            case _speedMov:
                // averageSpeed가 null이거나 아직 계산 전(0)일 때를 대비한 꼼꼼한 체크
                if (info has :averageSpeed && info.averageSpeed != null && info.averageSpeed > 0) {
                    dSpeedSubValue = metric ? info.averageSpeed * 3.6f : info.averageSpeed * 2.23694f;
                } else {
                    // 데이터가 아직 없을 때는 0.0으로 초기화하여 이전 값이 남지 않게 함
                    dSpeedSubValue = 0.0f;
                }
                break;
            case _speedAbs:
                // 절대 속도 (정지 시간 포함 전체)
                var et = (info has :elapsedTime && info.elapsedTime != null) ? info.elapsedTime / 1000.0f : 0.0f;
                var ed = (info has :elapsedDistance && info.elapsedDistance != null) ? info.elapsedDistance : 0.0f;
                dSpeedSubValue = (et > 0) ? (metric ? (ed / et) * 3.6f : (ed / et) * 2.23694f) : 0.0f;
                break;
            case _speedMax:
                if (info has :maxSpeed && info.maxSpeed != null) { dSpeedSubValue = metric ? info.maxSpeed * 3.6f : info.maxSpeed * 2.23694f; }
                break;
            case _speedLap:
                if (lapCount > 0) { dSpeedSubValue = (((lapCount - 1.0f) / lapCount) * lastLapSpeed) + ((1.0f / lapCount) * dSpeedValue); }
                lastLapSpeed = dSpeedSubValue;
                lapCount++;
                break;
        }

        var control = dSpeedSubValue * (_threshold / 100.0f);
        vMin = dSpeedSubValue - control;
        vMax = dSpeedSubValue + control;
    }

    function onUpdate(dc as Dc) as Void {
        _backgroundColor = getBackgroundColor();
        var bgIsBlack = (_backgroundColor == Graphics.COLOR_BLACK);
        
        // 1. 배경 및 텍스트 기본색 설정
        if (bgIsBlack) {
            if (gEdgeModel == _edge1050) { _backgroundColor = 0x17181D; }
            _textColor = Graphics.COLOR_WHITE;
        } else {
            _textColor = (gEdgeModel == _edge1050) ? 0x313152 : Graphics.COLOR_BLACK;
        }

        // 2. [워닝 해결] 단일 색상 반환 방식으로 변경된 getColor 호출
        var mainColor = getColor(_colorDefault, bgIsBlack);
        if (gColorHigh != _colorDefault || gColorLow != _colorDefault) {
            if (dSpeedValue > vMax) { 
                mainColor = getColor(gColorHigh, bgIsBlack); 
            } else if (dSpeedValue < vMin) { 
                mainColor = getColor(gColorLow, bgIsBlack); 
            }
        }
        if (!bgIsBlack && mainColor == Graphics.COLOR_BLACK) { mainColor = _textColor; }

        // 3. 배경 드로어블 설정
        var bgObj = View.findDrawableById("Background");
        if (bgObj != null && bgObj has :setColor) { (bgObj as Background).setColor(_backgroundColor); }

        // 4. [워닝 해결] 개별 변수 직접 할당 (Container access 방지)
        var mainDataText = View.findDrawableById("mainData") as Text;
        var subDataText  = View.findDrawableById("subData") as Text;
        var titleText    = View.findDrawableById("title") as Text;
        var mainUnitText = View.findDrawableById("mainUnit") as Text;
        var subUnitText  = View.findDrawableById("subUnit") as Text;
        var iconText     = View.findDrawableById("zzIcon") as Text;

        var mUnitStr = metric ? "K" : "M";
        var mSubUnitStr = metric ? "K" : "M";

        // 5. 데이터 렌더링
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

        // 6. 좌표 보정
        if (showTwoDecimal) {
            mainDataText.locX = (gFieldMode == _singleField) ? dc.getWidth() * 0.94 : dc.getWidth() * 0.48;
            subDataText.locX = dc.getWidth() * 0.94;
        }

        View.onUpdate(dc);
    }

    function onTimerLap() { lapCount = 1; lastLapSpeed = dSpeedValue; }
    function onTimerReset() { init_variables(); }

    // [최적화] 배열 인덱스 접근 워닝을 피하기 위해 단일 색상(ColorValue) 반환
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