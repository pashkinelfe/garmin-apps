// (c) Pavel Borisov <pashkin.elfe@gmail.com>
using Toybox.WatchUi;

class MetronomeDelegate extends WatchUi.BehaviorDelegate {

    hidden var mView;

    function initialize(view) {
        BehaviorDelegate.initialize();
        mView = view;
    }

    function onSelect() {
        mView.adjustBpm(1);
        return true;
    }

    function onPreviousPage() {
        mView.adjustBpm(-1);
        return true;
    }
}
