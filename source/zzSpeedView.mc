import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// If screen touch, this variable used in touchDelegate.mc 

class zzSpeedView extends WatchUi.DataField {

    enum {
        _edge1050,
        _edge1040,
        _edge840,
        _edgeexplore2
    }

    enum {
        _singleField,
        _doubleField,
        _quadrupleField
    }

    enum {
        _speedMov,
        _speedAbs,
        _speedMax,
        _speedLap,
        _none
    }

    hidden var dSpeedValue = 0.0f;
    hidden var dSpeedSubValue = 0.0f;

    hidden var lapCount = 0;
    hidden var lastLapSpeed = 0.0f;

    hidden var metric = true;

    hidden var gEdgeModel = _edge1040;
    hidden var gFieldMode = _singleField;

    hidden var dataMode = _speedMov;
    hidden var titleValue = "";

    hidden var mainFont;
    hidden var subFont;

    function initialize() {
        DataField.initialize();
        init_variables();
    }

    function init_variables() {
        dSpeedValue = 0.0f;
        dSpeedSubValue = 0.0f;

        lapCount = 0;
        lastLapSpeed = 0.0f;

        mainFont = WatchUi.loadResource(Rez.Fonts.mainFont);
        subFont = WatchUi.loadResource(Rez.Fonts.subFont);

        var settings = System.getDeviceSettings();
		if (settings.elevationUnits == System.UNIT_METRIC) {
            metric = true;
        } else {
            metric = false;
        }

        dataMode = Application.Properties.getValue("dataMode");
        titleValue = loadResource(Rez.Strings.speed_title);
        switch (dataMode) {
            case _speedMov:
                titleValue += "/" + loadResource(Rez.Strings.speedMov_title);
                break;
            case _speedAbs:
                titleValue += "/" + loadResource(Rez.Strings.speedAbs_title);
                break;
            case _speedMax:
                titleValue += "/" + loadResource(Rez.Strings.speedMax_title);
                break;
            case _speedLap:
                titleValue += "/" + loadResource(Rez.Strings.speedLap_title);
                break;
            default:
                titleValue += "";
        }
    }

    function onLayout(dc as Dc) as Void {
        getDeviceModels(dc.getWidth(), dc.getHeight());
        switch (gFieldMode) {
            case _singleField:
                View.setLayout(Rez.Layouts.singleLayout(dc));
                break;
            case _doubleField:
                View.setLayout(Rez.Layouts.doubleLayout(dc));
                break;
            case _quadrupleField:
                View.setLayout(Rez.Layouts.quadrupleLayout(dc));
                break;
            default:
                View.setLayout(Rez.Layouts.quadrupleLayout(dc));
        }
    }

    // Get the current device model
    function getDeviceModels(width, height) as Void {
        switch (width) {
            // Edge 1050
            case 239: // height : 162,160,159,158
                gEdgeModel = _edge1050;
                gFieldMode = _singleField;
                break;
            case 480: // height : 800, 399, 266,265, 319,318,316, 200,198, 162,160,159,158
                gEdgeModel = _edge1050;
                if (height > 315) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge 1030, 1030plus, 1040, 1040 Solar
            case 140: // height : 93, 92
                gEdgeModel = _edge1040;
                gFieldMode = _singleField;
                break;
            case 282: // height : 470, 234, 187,186, 155,154, 116,115, 93,92
                gEdgeModel = _edge1040;
                if (height > 185) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge 530, 540, 540 Solar, 830, 840, 840 Solar
            case 122: // height : 66,64,63,62
                gEdgeModel = _edge840;
                gFieldMode = _singleField;
                break;
            case 246: // height : 322, 160, 129,126, 106, 79, 66,64,63,62
                gEdgeModel = _edge840;
                if (height > 125) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge Explore2
            case 119: // height : 79
                gEdgeModel = _edgeexplore2;
                gFieldMode = _singleField;
                break;        
            case 240: // height : 400, 199, 159,158,156, 132, 100,98, 82,80,79,78
                gEdgeModel = _edgeexplore2;
                if (height > 155) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // For other devices, use the default layout
            default:
                gEdgeModel = _edge1040;
                gFieldMode = _singleField;
                break;
        }
        // System.println("Edge Model : " + gEdgeModel + ", Data Field : " + gFieldMode);        
    }

    function compute(info as Activity.Info) as Void {
        var val;
    	if (info has :currentSpeed && info.currentSpeed != null) {
            val = info.currentSpeed;
            dSpeedValue = metric ? val * 3.6 : val * 2.23694;
        } else {
            dSpeedValue = 0.0f;
            return;
        }

        switch (dataMode) {
            case _speedMov:
                if (info has :averageSpeed && info.averageSpeed != null) {
                    val = info.averageSpeed;
                    dSpeedSubValue = metric ? val * 3.6 : val * 2.23694;
                }
                break;
            case _speedAbs:
                var et; var ed;
                if (info has :elapsedTime && info.elapsedTime != null) {
                    et = info.elapsedTime / 1000.0;
                } else {
                    et = 0;
                }
                if (info has :elapsedDistance && info.elapsedDistance != null) {
                    ed = info.elapsedDistance;
                } else {
                    ed = 0;
                }
                if (et > 0) {
                    dSpeedSubValue = metric ? ed / et * 3.6 : ed / et * 2.23694;
                }
                break;
            case _speedMax:
                if (info has :maxSpeed && info.maxSpeed != null) {
                    val = info.maxSpeed;
                    dSpeedSubValue = metric ? val * 3.6 : val * 2.23694;
                }
                break;
            case _speedLap:
                var oldN = 0.0f;
                var newN = 0.0f;
                if (lapCount > 0) {
                    oldN = (lapCount - 1.0) / lapCount;
                    newN = 1.0 / lapCount;
                    dSpeedSubValue = oldN * lastLapSpeed + newN * dSpeedValue;
                    lastLapSpeed = dSpeedValue;
                    lapCount++;
                } else {
                    dSpeedSubValue = 0;
                    lastLapSpeed = dSpeedValue;
                    lapCount++;
                }
                break;
            default:
        }
    }

    function onTimerLap() {
        lapCount = 0;
        lastLapSpeed = 0.0f;
    }

    function onTimerReset() {
        init_variables();
    }

    function onUpdate(dc as Dc) as Void {
        var mBackgroundColor = getBackgroundColor();
        var mBgIsBlack = mBackgroundColor == Graphics.COLOR_BLACK;
        var mTextColor = Graphics.COLOR_WHITE;
        var mIconColor = Graphics.COLOR_BLUE;
        if (mBgIsBlack && (gEdgeModel == _edge1050)) {
            mBackgroundColor = 0x17181D;
        }

        (View.findDrawableById("Background") as Text).setColor(mBackgroundColor);

        var themedItems = {
            :zzIcon => View.findDrawableById("zzIcon") as Text,
            :title => View.findDrawableById("title") as Text,
            :mainData => View.findDrawableById("mainData") as Text,
            :mainUnit => View.findDrawableById("mainUnit") as Text,
            :subData => View.findDrawableById("subData") as Text,
            :subUnit => View.findDrawableById("subUnit") as Text
        };

        if (mBgIsBlack) {
            mTextColor = Graphics.COLOR_WHITE;
            mIconColor = Graphics.COLOR_BLUE;
        } else {
            mTextColor = Graphics.COLOR_BLACK;
            mIconColor = Graphics.COLOR_DK_BLUE;
        }
        
        themedItems[:zzIcon].setColor(mIconColor);
        themedItems[:title].setColor(mTextColor);
        themedItems[:mainData].setColor(mTextColor);
        themedItems[:mainUnit].setColor(mTextColor);
        themedItems[:subData].setColor(mTextColor);
        themedItems[:subUnit].setColor(mTextColor);

        themedItems[:zzIcon].setText("V");

        var mSpeedUnit = metric ? "K" : "M";

        if (dSpeedValue < 100) {
            themedItems[:mainData].setText(dSpeedValue.format("%.1f"));
        } else {
            themedItems[:mainData].setText(dSpeedValue.format("%d"));
        }

        themedItems[:mainUnit].setText(mSpeedUnit);

        if (dataMode == _none) {
            themedItems[:title].setText(titleValue);
            View.onUpdate(dc);
            return;
        }
        
        var mSubData = "";
        var mSubUnit = "";

        if (dSpeedSubValue < 100) {
            mSubData = dSpeedSubValue.format("%.1f");
        } else {
            mSubData = dSpeedSubValue.format("%d");
        }

        mSubUnit = mSpeedUnit;

        if (gFieldMode != _singleField) {
            themedItems[:title].setText(titleValue);
        } else {
            mSubUnit = metric ? "k" : "m";
        }

        themedItems[:subData].setText(mSubData);
        themedItems[:subUnit].setText(mSubUnit);

        View.onUpdate(dc);
    }
}