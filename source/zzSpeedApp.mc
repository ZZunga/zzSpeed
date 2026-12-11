import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class zzSpeedApp extends Application.AppBase {

    private var dataField;

    function initialize() {
        AppBase.initialize();
    }

    // 업데이트한 기기의 설정 화면에도 새 버전이 보이게 덮어쓴다
    const APP_VERSION = "2.0.4";

    // onStart() is called on application start up
    function onStart(state as Dictionary?) {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) {
    }

    //! Return the initial view of your application here
    function getInitialView() {
        // onStart() 는 백그라운드 프로세스에서도 불리는데 거기서는 설정값을 못 쓴다
        if (Application.Properties.getValue("appVersion") != APP_VERSION) {
            Application.Properties.setValue("appVersion", APP_VERSION);
        }
        dataField = new zzSpeedView();
        return [ dataField ];
    }

	// 세팅 변경되었으면 화면 업데이트
	function onSettingsChanged() {
		if (dataField != null) {
			dataField.init_variables();
			WatchUi.requestUpdate();
		}
	}
}

function getApp() as zzSpeedApp {
    return Application.getApp() as zzSpeedApp;
}