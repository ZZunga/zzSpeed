import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class zzSpeedApp extends Application.AppBase {

    private var dataField;

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) {
    }

    //! Return the initial view of your application here
    function getInitialView() {
        dataField = new zzSpeedView();
        return [ dataField ];
    }

	// 세팅 변경되었으면 화면 업데이트
	function onSettingsChanged() {
		dataField.init_variables();
	}
}

function getApp() as zzSpeedApp {
    return Application.getApp() as zzSpeedApp;
}