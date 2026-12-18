# Garmin Connect IQ Apps

(c) Pavel Borisov <pashkin.elfe@gmail.com>

Free to use, modify, and distribute.

## Apps

**HRChart** -- heart rate viewer with 6 views, cycled by the top-right
(Start/Stop) button. Available as a standalone app and a widget.
The last viewed mode is remembered across launches.

Views 0-2: time-series charts for 1.5, 3, and 6 hours.
Horizontal axis is time (oldest left, newest right). Vertical axis
is heart rate in BPM with labeled tick marks on the left. Each pixel
column shows the HR range (min to max) observed in that time slot,
colored by HR zone. The current HR and time window (1.5/3/6) are
shown in the header. Min and max HR values over the window are
labeled on the plot.

![Time-series 1.5h](screenshots/view0.png)
![Time-series 3h](screenshots/view1.png)
![Time-series 6h](screenshots/view2.png)

Views 3-5: HR density estimation for 1.5, 3, and 6 hours.
Horizontal axis is heart rate in BPM (min to max observed), with
numeric labels at the top. Vertical axis is relative density,
scaled so the peak fills the plot height. The filled area under
the curve is colored by HR zone. The curve is computed by counting
occurrences per integer BPM, then interpolating with a cubic
Hermite spline. A horizontal red line marks the full width at half
maximum (FWHM); the number above it is the dispersion in BPM.

![Distribution 1.5h](screenshots/view3.png)
![Distribution 3h](screenshots/view4.png)
![Distribution 6h](screenshots/view5.png)

**Metronome** -- vibration metronome. Shows BPM, vibrates at the set tempo.
Top-right button: +1 BPM, bottom-left (Up) button: -1 BPM. Vibration
starts 2 seconds after the last BPM change. Displays elapsed time and
battery drain for measurement. Battery consumption is about 10% per hour.

![Metronome](screenshots/metronome.png)

## Uploading pre-built binaries to the watch (macOS)

Pre-built binaries in `bin/v1.0/` are compiled for FR645 and FR645M.
To target a different watch, rebuild from source (see below).

Garmin watches use MTP (Media Transfer Protocol), which macOS does not
support natively. Use [OpenMTP](https://openmtp.ganeshrvel.com/) -- a
free, open-source Android file transfer app for macOS.

1. Install OpenMTP:
   ```
   brew install --cask openmtp
   ```
   Or download from https://openmtp.ganeshrvel.com/

2. Download `.prg` files from `bin/v1.0/` in this repo or from the
   [Releases](https://github.com/pashkinelfe/garmin-apps/releases) page.

3. Connect the watch via USB and open OpenMTP. The watch storage
   appears in the right panel.

4. Navigate to `GARMIN/APPS/` on the watch side.

5. Drag and drop the `.prg` files into `GARMIN/APPS/`.

6. Disconnect the watch. The apps appear in the watch menu after a
   few seconds.

The widget (HRChartWidget.prg) appears in the widget carousel; access it
by scrolling up/down from the watch face. The apps (HRChart.prg,
Metronome.prg) appear in the activity/apps list.

## Building from source (macOS)

### Install dependencies

1. Install Java (required by the Connect IQ compiler):
   ```
   brew install openjdk
   ```
   Then follow the brew instructions to symlink it, or add to PATH:
   ```
   export PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
   ```

2. Download the Connect IQ SDK Manager from
   https://developer.garmin.com/connect-iq/sdk/

   Unpack and run it. It will download the SDK and device files.
   The SDK installs to
   `~/Library/Application Support/Garmin/ConnectIQ/Sdks/<version>/`.

3. Generate a developer signing key (once, in the project directory):
   ```
   "$SDK/bin/monkeyc" -g developer_key
   ```
   This creates `developer_key.der` and `developer_key.pem`.

### Build

Set `SDK` to your SDK path:
```
SDK="$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks/connectiq-sdk-mac-8.1.0-2025-03-04-7ae1ed1cb"
```

Build each app:
```
"$SDK/bin/monkeyc" -f monkey-hrchart.jungle -d fr645 -o bin/v1.0/HRChart.prg -y developer_key.der
"$SDK/bin/monkeyc" -f monkey-hrchart-widget.jungle -d fr645 -o bin/v1.0/HRChartWidget.prg -y developer_key.der
"$SDK/bin/monkeyc" -f monkey-metronome.jungle -d fr645 -o bin/v1.0/Metronome.prg -y developer_key.der
```

These commands build for FR645. Replace `fr645` with your device id
for a different watch (see `"$SDK/bin/monkeyc" --list-devices`) and
add the device to the `<iq:products>` list in the manifest files.


