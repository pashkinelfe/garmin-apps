// (c) Pavel Borisov <pashkin.elfe@gmail.com>
using Toybox.Application;
using Toybox.WatchUi;

class MetronomeApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var view = new MetronomeView();
        return [view, new MetronomeDelegate(view)];
    }
}
