// (c) Pavel Borisov <pashkin.elfe@gmail.com>
using Toybox.Graphics;
using Toybox.WatchUi;
using Toybox.SensorHistory;
using Toybox.UserProfile;
using Toybox.Application;
using Toybox.Lang;
using Toybox.Time;
using Toybox.Timer;

class HRChartView extends WatchUi.View {

    hidden var mViewMode = 0;
    hidden var mColMin;
    hidden var mColMax;
    hidden var mColSum;
    hidden var mColCnt;
    hidden var mGW = 0;
    hidden var mTimer;
    hidden var mTick = 0;
    hidden var mCurHR = 0;
    hidden var mOMin = 255;
    hidden var mOMax = 0;
    hidden var mMinCol = 0;
    hidden var mMaxCol = 0;
    hidden var mSMin = 0;
    hidden var mSMax = 100;
    hidden var mRange = 100;
    hidden var mTSp = 10;
    hidden var mHasData = false;
    hidden var mZones = null;
    hidden var mDistMax = 0.0;
    hidden var mDRot;

    function initialize() {
        View.initialize();
        mDRot = [31,17,31, 18,31,16, 29,21,23, 21,21,31, 7,4,31,
                 23,21,29, 31,21,29, 1,29,3, 31,21,31, 23,21,31];
        var saved = Application.getApp().getProperty("viewMode");
        if (saved != null && saved >= 0 && saved <= 5) {
            mViewMode = saved;
        }
    }

    function onLayout(dc) {
        mGW = dc.getWidth() - 36;
        mColMin = new [mGW];
        mColMax = new [mGW];
        mColSum = new [mGW];
        mColCnt = new [mGW];
        reloadData();
        mTick = 1;
        onUpdate(dc);
    }

    function onShow() {
        reloadData();
        mTick = 1;
        mTimer = new Timer.Timer();
        mTimer.start(method(:onTimer), 3000, true);
        WatchUi.requestUpdate();
    }

    function onHide() {
        if (mTimer != null) {
            mTimer.stop();
            mTimer = null;
        }
    }

    function onTimer() as Void {
        WatchUi.requestUpdate();
    }

    function cycleView() {
        mViewMode = (mViewMode + 1) % 6;
        Application.getApp().setProperty("viewMode", mViewMode);
        mTick = 0;
        WatchUi.requestUpdate();
    }

    hidden function reloadData() {
        if (mViewMode < 3) {
            loadData();
        } else {
            loadDistData();
        }
    }

    hidden function loadData() {
        mZones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);

        var ti = mViewMode % 3;
        var spanMin = [90, 180, 360];
        var durSec = spanMin[ti] * 60;
        var nowSec = Time.now().value();
        var startSec = nowSec - durSec;

        for (var i = 0; i < mGW; i++) {
            mColMin[i] = 255; mColMax[i] = 0;
            mColSum[i] = 0; mColCnt[i] = 0;
        }

        mOMin = 255; mOMax = 0;
        mMinCol = 0; mMaxCol = 0;
        mCurHR = 0;

        try {
            var iter = SensorHistory.getHeartRateHistory({
                :period => new Time.Duration(durSec),
                :order => SensorHistory.ORDER_NEWEST_FIRST
            });
            if (iter != null) {
                var first = true;
                var s = iter.next();
                while (s != null) {
                    if (s.data != null) {
                        var hr = s.data.toNumber();
                        if (hr > 0 && hr < 255 && s.when != null) {
                            if (first) { mCurHR = hr; first = false; }
                            var sec = s.when.value();
                            if (sec < startSec) { break; }
                            if (sec <= nowSec) {
                                var elapsed = sec - startSec;
                                var col = (elapsed.toFloat() * mGW / durSec + 0.5).toNumber();
                                if (col >= mGW) { col = mGW - 1; }
                                if (col < 0) { col = 0; }
                                if (hr < mColMin[col]) { mColMin[col] = hr; }
                                if (hr > mColMax[col]) { mColMax[col] = hr; }
                                mColSum[col] = mColSum[col] + hr;
                                mColCnt[col] = mColCnt[col] + 1;
                                if (hr < mOMin) { mOMin = hr; mMinCol = col; }
                                if (hr > mOMax) { mOMax = hr; mMaxCol = col; }
                            }
                        }
                    }
                    s = iter.next();
                }
            }
        } catch (ex) {}

        mHasData = (mOMin <= mOMax);
        if (!mHasData) { return; }

        for (var i = 0; i < mGW; i++) {
            if (mColCnt[i] > 0) {
                mColSum[i] = mColSum[i] / mColCnt[i];
            }
        }

        var prev = -1;
        for (var i = 0; i < mGW; i++) {
            if (mColCnt[i] > 0) {
                if (prev >= 0 && i - prev > 1 && i - prev <= 3) {
                    var spanF = (i - prev).toFloat();
                    for (var j = prev + 1; j < i; j++) {
                        var t = (j - prev).toFloat() / spanF;
                        mColMin[j] = (mColMin[prev].toFloat() + (mColMin[i] - mColMin[prev]).toFloat() * t + 0.5).toNumber();
                        mColMax[j] = (mColMax[prev].toFloat() + (mColMax[i] - mColMax[prev]).toFloat() * t + 0.5).toNumber();
                        mColSum[j] = (mColSum[prev].toFloat() + (mColSum[i] - mColSum[prev]).toFloat() * t + 0.5).toNumber();
                        mColCnt[j] = 1;
                    }
                }
                prev = i;
            }
        }

        var pMin = (mOMin / 5) * 5;
        var pMax = ((mOMax + 4) / 5) * 5;
        if (pMax - pMin < 20) { pMax = pMin + 20; }
        mTSp = findTickSpacing(pMax - pMin);
        mSMin = (mOMin / mTSp) * mTSp;
        mSMax = ((mOMax + mTSp - 1) / mTSp) * mTSp;
        if (mSMax - mSMin < mTSp * 3) { mSMax = mSMin + mTSp * 4; }
        mRange = mSMax - mSMin;
    }

    hidden function loadDistData() {
        mZones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);

        var ti = mViewMode % 3;
        var spanMin = [90, 180, 360];
        var durSec = spanMin[ti] * 60;

        mOMin = 255; mOMax = 0;
        mCurHR = 0;
        mHasData = false;

        try {
            var iter = SensorHistory.getHeartRateHistory({
                :period => new Time.Duration(durSec),
                :order => SensorHistory.ORDER_NEWEST_FIRST
            });
            if (iter != null) {
                var first = true;
                var s = iter.next();
                while (s != null) {
                    if (s.data != null) {
                        var hr = s.data.toNumber();
                        if (hr > 0 && hr < 255) {
                            if (first) { mCurHR = hr; first = false; }
                            if (hr < mOMin) { mOMin = hr; }
                            if (hr > mOMax) { mOMax = hr; }
                        }
                    }
                    s = iter.next();
                }
            }
        } catch (ex) {}

        mHasData = (mOMin <= mOMax);
        if (!mHasData) { return; }

        var hrRange = mOMax - mOMin + 1;
        for (var i = 0; i < hrRange && i < mGW; i++) {
            mColMin[i] = 0;
        }

        try {
            var iter = SensorHistory.getHeartRateHistory({
                :period => new Time.Duration(durSec),
                :order => SensorHistory.ORDER_NEWEST_FIRST
            });
            if (iter != null) {
                var s = iter.next();
                while (s != null) {
                    if (s.data != null) {
                        var hr = s.data.toNumber();
                        if (hr > 0 && hr < 255) {
                            var idx = hr - mOMin;
                            if (idx < mGW) {
                                mColMin[idx] = mColMin[idx] + 1;
                            }
                        }
                    }
                    s = iter.next();
                }
            }
        } catch (ex) {}

        var span = hrRange - 1;
        if (span < 1) { span = 1; }
        var spanF = span.toFloat();
        var gwF = (mGW - 1).toFloat();
        var distMax = 0.0;
        for (var i = 0; i < mGW; i++) {
            var bpm = i.toFloat() * spanF / gwF;
            var idx = bpm.toNumber();
            var t = bpm - idx.toFloat();
            var p0 = ((idx > 0) ? mColMin[idx - 1] : mColMin[0]).toFloat();
            var p1 = mColMin[idx].toFloat();
            var p2 = ((idx + 1 < hrRange) ? mColMin[idx + 1] : mColMin[hrRange - 1]).toFloat();
            var p3 = ((idx + 2 < hrRange) ? mColMin[idx + 2] : mColMin[hrRange - 1]).toFloat();
            var ca = -p0 + 3.0*p1 - 3.0*p2 + p3;
            var cb = 2.0*p0 - 5.0*p1 + 4.0*p2 - p3;
            var cc = -p0 + p2;
            var cd = 2.0*p1;
            var val = (((ca * t + cb) * t + cc) * t + cd) / 2.0;
            if (val < 0.0) { val = 0.0; }
            mColCnt[i] = val;
            if (val > distMax) { distMax = val; }
        }
        mDistMax = distMax;
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (mColMin == null) { return; }

        if (mTick == 0) { reloadData(); }
        mTick = mTick + 1;
        if (mTick >= 10) { mTick = 0; }

        var w = dc.getWidth();

        drawHeader(dc, w);

        if (!mHasData) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, w / 2 - 10, Graphics.FONT_SMALL, "No data",
                        Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        if (mViewMode < 3) {
            drawChart(dc, w);
        } else {
            drawDist(dc, w);
        }
    }

    hidden function drawChart(dc, w) {
        var gL = 28; var gT = 38;
        var gBot = w - 24; var gH = gBot - gT;
        var gR = gL + mGW;
        var gHF = gH.toFloat();
        var rangeF = mRange.toFloat();

        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        for (var v = mSMin; v <= mSMax; v += mTSp) {
            var y = gBot - ((v - mSMin).toFloat() * gHF / rangeF + 0.5).toNumber();
            drawDottedH(dc, gL + 1, gR, y);
        }

        for (var i = 0; i < mGW; i++) {
            if (mColCnt[i] > 0) {
                var lo = mColMin[i];
                var hi = mColMax[i];
                if (i > 0 && mColCnt[i - 1] > 0) {
                    var pa = mColSum[i - 1];
                    if (pa < lo) { lo = pa; }
                    if (pa > hi) { hi = pa; }
                }
                if (i < mGW - 1 && mColCnt[i + 1] > 0) {
                    var na = mColSum[i + 1];
                    if (na < lo) { lo = na; }
                    if (na > hi) { hi = na; }
                }
                var yT = gBot - ((hi - mSMin).toFloat() * gHF / rangeF + 0.5).toNumber();
                var yB = gBot - ((lo - mSMin).toFloat() * gHF / rangeF + 0.5).toNumber();
                if (yB - yT < 2) { yB = yT + 2; }

                dc.setColor(zoneColor(mColSum[i], mZones), Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(gL + i, yT, 1, yB - yT + 1);
            }
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(gL, gT, gL, gBot);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        var tf = Graphics.FONT_XTINY;
        for (var v = mSMin; v <= mSMax; v += mTSp) {
            var y = gBot - ((v - mSMin).toFloat() * gHF / rangeF + 0.5).toNumber();
            dc.drawLine(gL - 2, y, gL, y);
            if (v == mSMin) {
                dc.drawText(gL + 50, y - 4, tf, v.toString(),
                            Graphics.TEXT_JUSTIFY_LEFT);
            } else if (v + mTSp > mSMax) {
                dc.drawText(gL + 6, y + 1, tf, v.toString(),
                            Graphics.TEXT_JUSTIFY_LEFT);
            } else if (v == mSMin + mTSp) {
                dc.drawText(gL + 6, y + 1, tf, v.toString(),
                            Graphics.TEXT_JUSTIFY_LEFT);
            } else {
                dc.drawText(gL - 4, y - 7, tf, v.toString(),
                            Graphics.TEXT_JUSTIFY_RIGHT);
            }
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var af = Graphics.FONT_XTINY;
        var yMaxBar = gBot - ((mOMax - mSMin).toFloat() * gHF / rangeF + 0.5).toNumber();
        var xMax = gL + mMaxCol;
        if (xMax < gL + 20) { xMax = gL + 20; }
        if (xMax > gR - 20) { xMax = gR - 20; }
        dc.drawText(xMax, yMaxBar + 2, af, mOMax.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);
        var yMinBar = gBot - ((mOMin - mSMin).toFloat() * gHF / rangeF + 0.5).toNumber();
        var xMin = gL + mMinCol;
        if (xMin < gL + 20) { xMin = gL + 20; }
        if (xMin > gR - 20) { xMin = gR - 20; }
        dc.drawText(xMin, yMinBar - 14, af, mOMin.toString(),
                    Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function drawDist(dc, w) {
        var gL = 28; var gT = 38;
        var gBot = w - 24; var gH = gBot - gT;
        var gR = gL + mGW;

        var span = mOMax - mOMin;
        if (span < 1) { span = 1; }

        var hTSp = findTickSpacing(span);
        var hMin = (mOMin / hTSp) * hTSp;
        var hMax = ((mOMax + hTSp - 1) / hTSp) * hTSp;

        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        for (var v = hMin; v <= hMax; v += hTSp) {
            if (v >= mOMin && v <= mOMax) {
                var x = gL + (v - mOMin) * (mGW - 1) / span;
                drawDottedV(dc, x, gT, gBot);
            }
        }

        if (mDistMax > 0.0) {
            var gHF = gH.toFloat();
            var spanF = span.toFloat();
            var gwF = (mGW - 1).toFloat();
            for (var i = 0; i < mGW; i++) {
                var v = mColCnt[i];
                if (v > 0.0) {
                    var barH = (v * gHF / mDistMax + 0.5).toNumber();
                    if (barH < 1) { barH = 1; }
                    var yT = gBot - barH;
                    var hr = mOMin + (i.toFloat() * spanF / gwF + 0.5).toNumber();
                    dc.setColor(zoneColor(hr, mZones), Graphics.COLOR_TRANSPARENT);
                    dc.fillRectangle(gL + i, yT, 1, barH);
                }
            }
        }

        if (mDistMax > 0.0) {
            var half = mDistMax / 2.0;
            var spanF = span.toFloat();
            var gwF = (mGW - 1).toFloat();
            var xL = -1;
            var xR = -1;
            for (var i = 0; i < mGW; i++) {
                if (mColCnt[i] >= half) {
                    if (xL < 0) { xL = i; }
                    xR = i;
                }
            }
            if (xL >= 0) {
                var yH = gBot - (gH.toFloat() / 2.0 + 0.5).toNumber();
                dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(gL + xL, yH, xR - xL + 1, 2);
                var bpmL = mOMin.toFloat() + xL.toFloat() * spanF / gwF;
                var bpmR = mOMin.toFloat() + xR.toFloat() * spanF / gwF;
                var fwhm = (bpmR - bpmL + 0.5).toNumber();
                if (fwhm < 1) { fwhm = 1; }
                var label = fwhm.toString();
                var lf = Graphics.FONT_XTINY;
                var lw = dc.getTextDimensions(label, lf);
                var lx;
                var just;
                if (gL + xR + 4 + lw[0] < gR) {
                    lx = gL + xR + 4;
                    just = Graphics.TEXT_JUSTIFY_LEFT;
                } else {
                    lx = gL + xL - 4;
                    just = Graphics.TEXT_JUSTIFY_RIGHT;
                }
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                dc.fillRectangle(lx - (just == Graphics.TEXT_JUSTIFY_RIGHT ? lw[0] : 0),
                                 yH - 7, lw[0], lw[1]);
                dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
                dc.drawText(lx, yH - 8, lf, label, just);
            }
        }

        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(gL, gT, gL, gBot);
        dc.drawLine(gL, gBot, gR, gBot);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);

        drawRotNum(dc, gL + 2, gT + 2, mOMin);
        drawRotNum(dc, gR - 12, gT + 2, mOMax);

        for (var v = hMin; v <= hMax; v += hTSp) {
            if (v > mOMin && v < mOMax) {
                var x = gL + (v - mOMin) * (mGW - 1) / span;
                if (x - gL > 14 && gR - x > 14) {
                    dc.drawLine(x, gT, x, gT - 3);
                    drawRotNum(dc, x - 5, gT + 2, v);
                }
            }
        }
    }

    hidden function drawHeader(dc, w) {
        var hrText = mCurHR.toString();
        var hrFont = Graphics.FONT_NUMBER_MEDIUM;
        var hrDims = dc.getTextDimensions(hrText, hrFont);
        var heartSz = 20;
        var gap = 4;
        var hrPartW = heartSz + gap + hrDims[0];
        var sx = (w - hrPartW) / 2 - 3;

        drawHeart(dc, sx + heartSz / 2, hrDims[1] / 2 + 2, heartSz);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(sx + heartSz + gap, 2, hrFont, hrText,
                    Graphics.TEXT_JUSTIFY_LEFT);

        var ti = mViewMode % 3;
        var label = "6";
        if (ti == 0) { label = "1.5"; }
        else if (ti == 1) { label = "3"; }
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(190, 12, Graphics.FONT_XTINY, label,
                    Graphics.TEXT_JUSTIFY_RIGHT);
    }

    hidden function drawHeart(dc, cx, cy, sz) {
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        var r = sz / 3;
        dc.fillCircle(cx - r + 1, cy - 1, r);
        dc.fillCircle(cx + r - 1, cy - 1, r);
        dc.fillPolygon([
            [cx - sz / 2, cy],
            [cx, cy + sz / 2],
            [cx + sz / 2, cy]
        ]);
    }

    hidden function drawDottedH(dc, x1, x2, y) {
        var x = x1;
        while (x < x2) {
            dc.drawPoint(x, y);
            x = x + 8;
        }
    }

    hidden function drawDottedV(dc, x, y1, y2) {
        var y = y1;
        while (y < y2) {
            dc.drawPoint(x, y);
            y = y + 8;
        }
    }

    hidden function drawRotNum(dc, x, y, num) {
        var text = num.toString();
        var dy = 0;
        for (var i = 0; i < text.length(); i++) {
            var d = text.substring(i, i + 1).toNumber();
            var base = d * 3;
            for (var row = 0; row < 3; row++) {
                var bits = mDRot[base + row];
                for (var col = 0; col < 5; col++) {
                    if ((bits & (16 >> col)) != 0) {
                        dc.fillRectangle(x + col * 2, y + dy + row * 2, 2, 2);
                    }
                }
            }
            dy = dy + 8;
        }
    }


    hidden function findTickSpacing(range) {
        var spacings = [5, 10, 15, 20, 25, 30, 40, 50];
        for (var i = 0; i < spacings.size(); i++) {
            var n = range / spacings[i] + 1;
            if (n >= 4 && n <= 6) {
                return spacings[i];
            }
        }
        return 10;
    }

    hidden function zoneColor(hr, zones) {
        if (zones != null && zones.size() >= 6) {
            if (hr < zones[1]) { return 0xAAAAAA; }
            if (hr < zones[2]) { return 0x00AAFF; }
            if (hr < zones[3]) { return 0x55FF00; }
            if (hr < zones[4]) { return 0xFFAA00; }
            return 0xFF0000;
        }
        if (hr < 100) { return 0xAAAAAA; }
        if (hr < 120) { return 0x00AAFF; }
        if (hr < 140) { return 0x55FF00; }
        if (hr < 160) { return 0xFFAA00; }
        return 0xFF0000;
    }
}
