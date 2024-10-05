import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// If screen touch, this variable used in touchDelegate.mc 

class zzSpeedView extends WatchUi.DataField {

    enum {
        Edge1050,
        Edge1040,
        Edge840,
        EdgeExplore
    }

    enum {
        HalfField,
        FullField,
        DoubleField
    }

    enum {
        mSpeedMov,
        mSpeedAbs,
        mSpeedMax,
        mNone
    }

    private var mSpeedValue = 0.0f;
    private var mSpeedSubValue = 0.0f;

    private var metric = true;

    private var mEdgeModel = Edge1040;
    private var mFieldMode = HalfField;

    private var mDataMode = mSpeedMov;
    private var mTitleValue = "";

    private var mainFont;
    private var subFont;

    function initialize() {
        DataField.initialize();
        initVariables();
    }

    function initVariables() {
        mainFont = WatchUi.loadResource(Rez.Fonts.mainFont);
        subFont = WatchUi.loadResource(Rez.Fonts.subFont);

        var settings = System.getDeviceSettings();
		if (settings.elevationUnits == System.UNIT_METRIC) {
            metric = true;
        } else {
            metric = false;
        }

        mDataMode = Application.Properties.getValue("mDataMode");
        mTitleValue = loadResource(Rez.Strings.mSpeed_title);
        switch (mDataMode) {
            case mSpeedMov :
                mTitleValue += "/" + loadResource(Rez.Strings.mSpeedMov_title);
                break;
            case mSpeedAbs :
                mTitleValue += "/" + loadResource(Rez.Strings.mSpeedAbs_title);
                break;
            case mSpeedMax :
                mTitleValue += "/" + loadResource(Rez.Strings.mSpeedMax_title);
                break;
            default:
                mTitleValue += "";
        }
    }

    function onLayout(dc as Dc) as Void {
        getDeviceModels(dc.getWidth(), dc.getHeight());
        switch (mFieldMode) {
            case FullField:
                View.setLayout(Rez.Layouts.FullLayout(dc));
                break;
            case DoubleField:
                View.setLayout(Rez.Layouts.DoubleLayout(dc));
                break;
            default:
                View.setLayout(Rez.Layouts.HalfLayout(dc));
        }
    }

    // Get the current device model
    function getDeviceModels(width, height) as Void {
        switch (width) {
            // Edge 1050
            case 239: // height : 162,160,159,158
                mEdgeModel = Edge1050;
                mFieldMode = HalfField;
                break;
            case 480: // height : 800, 399, 266,265, 319,318,316, 200,198, 162,160,159,158
                mEdgeModel = Edge1050;
                if (height > 315) {
                    mFieldMode = DoubleField;
                } else {
                    mFieldMode = FullField;
                }
                break;
            // Edge 1030, 1030plus, 1040, 1040 Solar
            case 140: // height : 93, 92
                mEdgeModel = Edge1040;
                mFieldMode = HalfField;
                break;
            case 282: // height : 470, 234, 187,186, 155,154, 116,115, 93,92
                mEdgeModel = Edge1040;
                if (height > 185) {
                    mFieldMode = DoubleField;
                } else {
                    mFieldMode = FullField;
                }
                break;
            // Edge 530, 540, 540 Solar, 830, 840, 840 Solar
            case 122: // height : 66,64,63,62
                mEdgeModel = Edge840;
                mFieldMode = HalfField;
                break;
            case 246: // height : 322, 160, 129,126, 106, 79, 66,64,63,62
                mEdgeModel = Edge840;
                if (height > 125) {
                    mFieldMode = DoubleField;
                } else {
                    mFieldMode = FullField;
                }
                break;
            // Edge Explore2
            case 119: // height : 79
                mEdgeModel = EdgeExplore;
                mFieldMode = HalfField;
                break;        
            case 240: // height : 400, 199, 159,158,156, 132, 100,98, 82,80,79,78
                mEdgeModel = EdgeExplore;
                if (height > 155) {
                    mFieldMode = DoubleField;
                } else {
                    mFieldMode = FullField;
                }
                break;
            // For other devices, use the default layout
            default:
                mEdgeModel = Edge1040;
                mFieldMode = HalfField;
                break;
        }
        // System.println("Edge Model : " + mEdgeModel + ", Data Field : " + mFieldMode);        
    }

    function compute(info as Activity.Info) as Void {
        var val;
    	if (info has :currentSpeed && info.currentSpeed != null) {
            val = info.currentSpeed;
            mSpeedValue = metric ? val * 3.6 : val * 2.23694;
        } else {
            mSpeedValue = 0.0f;
            return;
        }

        switch (mDataMode) {
            case mSpeedMov :
                if (info has :averageSpeed && info.averageSpeed != null) {
                    val = info.averageSpeed;
                    mSpeedSubValue = metric ? val * 3.6 : val * 2.23694;
                }
                break;
            case mSpeedAbs :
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
                    mSpeedSubValue = metric ? ed / et * 3.6 : ed / et * 2.23694;
                }
                break;
            case mSpeedMax :
                if (info has :maxSpeed && info.maxSpeed != null) {
                    val = info.maxSpeed;
                    mSpeedSubValue = metric ? val * 3.6 : val * 2.23694;
                }
                break;
            default:
        }
    }
    
    function onUpdate(dc as Dc) as Void {
        var mBackgroundColor = getBackgroundColor();
        var mBgIsBlack = mBackgroundColor == Graphics.COLOR_BLACK;
        var mTextColor = Graphics.COLOR_WHITE;
        var mIconColor = Graphics.COLOR_BLUE;
        if (mBgIsBlack && (mEdgeModel == Edge1050)) {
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
            themedItems[:zzIcon].setColor(mIconColor);
            themedItems[:title].setColor(mTextColor);
            themedItems[:mainData].setColor(mTextColor);
            themedItems[:mainUnit].setColor(mTextColor);
            themedItems[:subData].setColor(mTextColor);
            themedItems[:subUnit].setColor(mTextColor);
        }

        themedItems[:zzIcon].setText("V");

        var mSpeedUnit = metric ? "K" : "M";

        if (mSpeedValue < 100) {
            themedItems[:mainData].setText(mSpeedValue.format("%.1f"));
        } else {
            themedItems[:mainData].setText(mSpeedValue.format("%d"));
        }

        themedItems[:mainUnit].setText(mSpeedUnit);

        if (mDataMode == mNone) {
            themedItems[:title].setText(mTitleValue);
            View.onUpdate(dc);
            return;
        }
        
        var mSubData = "";
        var mSubUnit = "";

        if (mSpeedSubValue < 100) {
            mSubData = mSpeedSubValue.format("%.1f");
        } else {
            mSubData = mSpeedSubValue.format("%d");
        }

        mSubUnit = mSpeedUnit;

        if (mFieldMode != HalfField) {
            themedItems[:title].setText(mTitleValue);
        } else {
            mSubUnit = metric ? "k" : "m";
        }

        themedItems[:subData].setText(mSubData);
        themedItems[:subUnit].setText(mSubUnit);

        View.onUpdate(dc);
    }
}