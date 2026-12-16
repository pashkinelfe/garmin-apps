// (c) Pavel Borisov <pashkin.elfe@gmail.com>
using Toybox.WatchUi;

class HRChartDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;

    function initialize(view) {
        BehaviorDelegate.initialize();
        mView = view;
    }

    function onSelect() {
        mView.cycleView();
        return true;
    }
}
