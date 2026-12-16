// (c) Pavel Borisov <pashkin.elfe@gmail.com>
using Toybox.Graphics;
using Toybox.WatchUi;
using Toybox.Application;
using Toybox.Timer;
using Toybox.Attention;
using Toybox.System;
using Toybox.Time;

class MetronomeView extends WatchUi.View {

    hidden var mBpm = 80;
    hidden var mDelayTimer;
    hidden var mVibeTimer;
    hidden var mVibrating = false;
    hidden var mStartTime = null;
    hidden var mStartBat = null;
    hidden var mStatTimer;
    hidden var mVibeStart;
    hidden var mBeatCount;

    function initialize() {
        View.initialize();
        var saved = Application.getApp().getProperty("bpm");
        if (saved != null && saved >= 20 && saved <= 300) {
            mBpm = saved;
        }
    }

    function onShow() {
        mDelayTimer = new Timer.Timer();
        mVibeTimer = new Timer.Timer();
        mDelayTimer.start(method(:onDelayDone), 2000, false);
        WatchUi.requestUpdate();
    }

    function onHide() {
        if (mStatTimer != null) {
            mStatTimer.stop();
            mStatTimer = null;
        }
        if (mVibeTimer != null) {
            mVibeTimer.stop();
            mVibeTimer = null;
        }
        if (mDelayTimer != null) {
            mDelayTimer.stop();
            mDelayTimer = null;
        }
        mVibrating = false;
    }

    function adjustBpm(delta) {
        mBpm = mBpm + delta;
        if (mBpm < 20) { mBpm = 20; }
        if (mBpm > 300) { mBpm = 300; }
        Application.getApp().setProperty("bpm", mBpm);

        if (mVibrating) {
            mVibeTimer.stop();
            mVibrating = false;
            mVibeStart = System.getTimer();
            mBeatCount = 0;
        }
        mDelayTimer.stop();
        mDelayTimer.start(method(:onDelayDone), 2000, false);
        WatchUi.requestUpdate();
    }

    function onDelayDone() as Void {
        mVibrating = true;
        var stats = System.getSystemStats();
        mStartBat = stats.battery.toNumber();
        mStartTime = Time.now().value();
        mStatTimer = new Timer.Timer();
        mStatTimer.start(method(:onStatTick), 10000, true);
        mVibeStart = System.getTimer();
        mBeatCount = 0;
        doVibe();
        scheduleNextBeat();
        WatchUi.requestUpdate();
    }

    function onVibe() as Void {
        doVibe();
        scheduleNextBeat();
    }

    hidden function scheduleNextBeat() {
        mBeatCount++;
        var interval = 60000 / mBpm;
        var nextTime = mVibeStart + mBeatCount * interval;
        var delay = nextTime - System.getTimer();
        if (delay < 1) { delay = 1; }
        mVibeTimer.start(method(:onVibe), delay, false);
    }

    function onStatTick() as Void {
        WatchUi.requestUpdate();
    }

    hidden function doVibe() {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(100, 50)]);
        }
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var w = dc.getWidth();
        var h = dc.getHeight();
        var text = mBpm.toString();
        var font = Graphics.FONT_NUMBER_HOT;
        var dims = dc.getTextDimensions(text, font);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, (h - dims[1]) / 2 - 16, font, text,
                    Graphics.TEXT_JUSTIFY_CENTER);

        if (mStartTime != null) {
            var elapsed = Time.now().value() - mStartTime;
            var mins = elapsed / 60;
            var secs = elapsed % 60;
            var stats = System.getSystemStats();
            var curBat = stats.battery.toNumber();
            var drop = mStartBat - curBat;

            var sf = Graphics.FONT_SMALL;
            var timeStr = mins.toString() + ":" + (secs < 10 ? "0" : "") + secs.toString();
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, (h + dims[1]) / 2 - 12, sf, timeStr,
                        Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(w / 2, (h + dims[1]) / 2 + 8, sf,
                        "bat -" + drop.toString() + "%",
                        Graphics.TEXT_JUSTIFY_CENTER);
        }
    }
}
