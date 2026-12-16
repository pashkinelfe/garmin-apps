// (c) Pavel Borisov <pashkin.elfe@gmail.com>
using Toybox.Application;
using Toybox.WatchUi;

class HRChartApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var view = new HRChartView();
        return [view, new HRChartDelegate(view)];
    }
}
