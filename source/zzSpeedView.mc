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

    enum {
        _colorDefault,
        _colorRed,
        _colorOrange,
        _colorYellow,
        _colorYellowOrange,
        _colorGreen,
        _colorBlue,
        _colorPurple,
        _colorPink,
        _colorPinkRed,
        _colorGray
    }

    hidden var dSpeedValue = 0.0f;
    hidden var dSpeedSubValue = 0.0f;

    hidden var lapCount = 0;
    hidden var lastLapSpeed = 0.0f;

    hidden var metric = true;

    hidden var gEdgeModel = _edge1040;
    hidden var gFieldMode = _singleField;
    hidden var gColorHigh = _colorDefault;
    hidden var gColorLow = _colorDefault;

    hidden var dataMode = _speedMov;
    hidden var showTwoDecimal = false;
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
        showTwoDecimal = Application.Properties.getValue("showTwoDecimal");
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

        gColorHigh = Application.Properties.getValue("colorHigh");
        gColorLow = Application.Properties.getValue("colorLow");
    }

    function getColor(val) {
        switch(val) {
            case _colorRed:
                return [Graphics.COLOR_RED, Graphics.COLOR_DK_RED];
            case _colorOrange:
                return [Graphics.COLOR_ORANGE, Graphics.COLOR_ORANGE];
            case _colorYellow:
                return [Graphics.COLOR_YELLOW, Graphics.COLOR_YELLOW];
            case _colorYellowOrange:
                return [Graphics.COLOR_YELLOW, Graphics.COLOR_ORANGE];
            case _colorGreen:
                return [Graphics.COLOR_GREEN, Graphics.COLOR_DK_GREEN];
            case _colorBlue:
                return [Graphics.COLOR_BLUE, Graphics.COLOR_DK_BLUE];
            case _colorPurple:
                return [Graphics.COLOR_PURPLE, Graphics.COLOR_PURPLE];
            case _colorPink:
                return [Graphics.COLOR_PINK, Graphics.COLOR_PINK];
            case _colorPinkRed:
                return [Graphics.COLOR_PINK, Graphics.COLOR_DK_RED];
            case _colorGray:
                return [Graphics.COLOR_LT_GRAY, Graphics.COLOR_DK_GRAY];
            default:
                return [Graphics.COLOR_WHITE, Graphics.COLOR_BLACK];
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
                if (height > 310) {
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
                if (height > 180) {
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
                if (height > 120) {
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
                if (height > 150) {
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
        var val = 0.0f;
        dSpeedValue = 0.0f;
    	if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                dSpeedValue = metric ? val * 3.6 : val * 2.23694;
            }
        }
        val = 0.0f;
        switch (dataMode) {
            case _speedMov:
                if (info has :averageSpeed) {
                    val = info.averageSpeed;
                    if (val != null) {
                        dSpeedSubValue = metric ? val * 3.6 : val * 2.23694;
                    }
                }
                break;
            case _speedAbs:
                var et; var ed;
                if (info has :elapsedTime) {
                    val = info.elapsedTime;
                    if (val != null) {
                        et = val / 1000.0;
                    } else {
                        et = 0;
                    }
                } else {
                    et = 0;
                }
                val = 0.0f;
                if (info has :elapsedDistance) {
                    val = info.elapsedDistance;
                    if (val != null) {
                        ed = val;
                    } else {
                        ed = 0;
                    }
                } else {
                    ed = 0;
                }
                if (et > 0) {
                    dSpeedSubValue = metric ? ed / et * 3.6 : ed / et * 2.23694;
                }
                break;
            case _speedMax:
                if (info has :maxSpeed) {
                    val = info.maxSpeed;
                    if (val != null) {
                        dSpeedSubValue = metric ? val * 3.6 : val * 2.23694;
                    }
                }
                break;
            case _speedLap:
                var oldN = 0.0f;
                var newN = 0.0f;
                if (lapCount > 0) {
                    oldN = (lapCount - 1.0) / lapCount;
                    newN = 1.0 / lapCount;
                    dSpeedSubValue = oldN * lastLapSpeed + newN * dSpeedValue;
                } else {
                    dSpeedSubValue = 0;
                }
                lastLapSpeed = dSpeedSubValue;
                lapCount++;
                break;
            default:
        }
    }

    function onTimerLap() {
        lapCount = 1;
        lastLapSpeed = dSpeedValue;
    }

    function onTimerReset() {
        init_variables();
    }

    function onUpdate(dc as Dc) as Void {
        var backgroundColor = getBackgroundColor();
        var bgIsBlack = backgroundColor == Graphics.COLOR_BLACK;
        var textColor = Graphics.COLOR_WHITE;
        var iconColor = Graphics.COLOR_BLUE;
        var mainColor;
        if (bgIsBlack && (gEdgeModel == _edge1050)) {
            backgroundColor = 0x17181D;
        }

        var themedItems = {
            :zzIcon => View.findDrawableById("zzIcon") as Text,
            :title => View.findDrawableById("title") as Text,
            :mainData => View.findDrawableById("mainData") as Text,
            :mainUnit => View.findDrawableById("mainUnit") as Text,
            :subData => View.findDrawableById("subData") as Text,
            :subUnit => View.findDrawableById("subUnit") as Text
        };

        var themeColor;
        if (gColorHigh == _colorDefault && gColorLow == _colorDefault) {
            themeColor = getColor(_colorDefault);
        } else if (dSpeedValue != null) {
            var variations = getVariations();
            if (dSpeedValue > variations[:max]) {
                themeColor = getColor(gColorHigh);
            } else if (dSpeedValue < variations[:min]) {
                themeColor = getColor(gColorLow);
            } else {
                themeColor = getColor(_colorDefault);
            }
						
        } else {
            themeColor = getColor(_colorDefault);
        }

        if (bgIsBlack) {
            if (gEdgeModel == _edge1050) {
                backgroundColor = 0x17181D;
            }
            mainColor = themeColor[0];
            textColor = Graphics.COLOR_WHITE;
            iconColor = Graphics.COLOR_BLUE;
        } else {
            if (gEdgeModel == _edge1050) {
                textColor = 0x313152;
            } else {
                textColor = Graphics.COLOR_BLACK;
            }
            if (themeColor[1] != Graphics.COLOR_BLACK) {
                mainColor = themeColor[1];
            } else {
                mainColor = textColor;
            }
            iconColor = Graphics.COLOR_DK_BLUE;
        }
        
        (View.findDrawableById("Background") as Text).setColor(backgroundColor);

        themedItems[:zzIcon].setColor(iconColor);
        themedItems[:title].setColor(textColor);
        themedItems[:mainData].setColor(mainColor);
        themedItems[:mainUnit].setColor(textColor);
        themedItems[:subData].setColor(textColor);
        themedItems[:subUnit].setColor(textColor);

        themedItems[:zzIcon].setText("V");

        var mSpeedUnit = metric ? "K" : "M";

        if (dSpeedValue < 100) {
            themedItems[:mainData].setText(dSpeedValue.format("%.1f"));
        } else {
            themedItems[:mainData].setText(dSpeedValue.format("%d"));
        }
        if (showTwoDecimal) {
            themedItems[:mainData].setText(dSpeedValue.format("%.2f"));
            if (gFieldMode == _singleField) {
                themedItems[:mainData].locX = dc.getWidth() * 0.94;
            } else {
                themedItems[:mainData].locX = dc.getWidth() * 0.48;
            }
            themedItems[:mainUnit].setVisible(false);            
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
        if (showTwoDecimal) {
            mSubData = dSpeedSubValue.format("%.2f");
            if (gFieldMode == _singleField) {
                themedItems[:subData].locX = dc.getWidth() * 0.94;
            } else {
                themedItems[:subData].locX = dc.getWidth() * 0.94;
            }
            themedItems[:subUnit].setVisible(false);         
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

    function getVariations() as Dictionary {
        var threshold = Application.Properties.getValue("threshold");
        var compareable = getComparableSpeed();
        var control = compareable * (threshold/100.0);

        return {
            :min => compareable - control,
            :max => compareable + control
        };
    }

	function getComparableSpeed() as Numeric {
		//var SpeedMode = Application.Properties.getValue("SpeedMode");
		//if (SpeedMode == MODE_PERSONAL) {
		//	return Application.Properties.getValue("personalSpeed");
		//}
		return dSpeedSubValue;
	}
}