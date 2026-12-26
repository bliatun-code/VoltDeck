# VoltDeck

[Display gallery: Deck and Digital with/without a picture, settings and telemetry sources](Display-gallery.md)

## Features

- Full-screen dashboard with radio-theme, black or custom background.
- Active model name and optional reuse of the selected model image.
- Pack voltage, current, consumed or remaining mAh, and remaining percent.
- Smart Fuel with adjustable warnings at connection and a separate battery reserve.
- Alerts for low battery and low receiver voltage, on from the start.
- One page for every telemetry sensor, with suggestions, remapping and recovery of matching source selections.
- Current and elapsed flight time at minimum pack voltage.
- Receiver signal and voltage readings, transmitter battery and a timer.
- Configurable lower deck: a custom source, RPM, electrical input power,
  average cell voltage, or supported combinations.
- Numeric or retro LCD meter presentation.
- Measured RPM or a clearly labelled KV-and-voltage estimate.
- Optional per-model flight counter and bounded RF history.
- Source-named RSSI/VFR readings and independent visual signal profiles.

See the [illustrated configuration guide](Configuration.md) or the
[Norwegian guide](Konfigurasjon-norsk.md) for settings and illustrated examples.

## Installation

Back up the ETHOS models and **all** of `/scripts/` first. Download [VoltDeck-2026.12-v3.zip](https://github.com/bliatun-code/VoltDeck/releases/download/voltdeck-2026.12-v3/VoltDeck-2026.12-v3.zip) from the [release assets](https://github.com/bliatun-code/VoltDeck/releases/tag/voltdeck-2026.12-v3).

- In **FrSky Suite → Lua library → Install Lua Scripts**, select the complete ZIP and click **Install scripts**.
- For manual installation, extract all six files into `/scripts/VoltDeck/`. Keep both Lua files together.

Restart ETHOS after installation.
On first installation, create a full-screen widget area and select **VoltDeck**. Choose your model's
sensors in **Sensor setup**, then set chemistry, capacity and cell count under **Battery**.
Check **RX voltage limit** under **Alerts** against your receiver supply.
Open **Configure widget** from the widget menu and check the version at the top.
Suite displays this release as **26.12.3**.
If Suite's installed entry has not refreshed, leave and reopen **Lua library**.

If the widget still shows an older version after restarting, reconnect the radio,
remove only `/scripts/VoltDeck/main.luac` and restart ETHOS again.

## Display style and model picture

Deck pairs a vertical battery indicator with pack voltage, current and capacity. Hide the picture to see your battery reserve. Digital puts input power and current first. When live power is already shown, the lower power row can show the peak and scale.

**Image source** is independent in both styles: **Selected model**, **Image file** or **Hidden**. Hidden gives the picture area to larger readings. In Deck, a selected model picture keeps the familiar composition. A failed image keeps its area and shows the error; missing telemetry also retains instrument positions.

Changing style or image does not change calculation methods, telemetry sources, units, alerts, acceptance or flight logging. Inactive fields retain their saved values.

Choose a full-screen area if the widget shows **Full screen required**. The app retries automatically if it shows **Screen size unavailable**. Sources and settings are retained.

## Upgrading and rollback

Keep the widget and saved settings on the model. Older models retain their battery method. Smart Fuel and blank battery fields use VD9. Custom start thresholds use VD10. A changed **Battery reserve** or **RX voltage limit**, or **Alert on estimate** or **Low RX voltage alert** turned off, uses VD11, which 2026.12-v2 cannot read. November releases cannot read VD9 or later. For rollback, restore the model and scripts from the same backup, including the exact original file pairs. See [backup and rollback](Configuration.md#backup-and-rollback).

## Sensor setup

Discover sensors in ETHOS and open **Configure widget → Sensor setup**. Use **Suggest** on a new model or **Remap** to review and change existing links. Suggestions are not saved until you confirm. A completely empty source list may offer **Source backup → Review... → Restore**. See [sensor setup](Configuration.md#sensor-setup) for details. On 1.6.8 you pick each sensor yourself on the same page.

## Remaining battery

### Smart Fuel

New setups start with Smart Fuel. Use a LiPo or LiHV and select voltage, current and consumed mAh from the same pack. Choose **Arm switch** under Flight log for manual acceptance. Disarm, stop the motor and keep current low for the ten-second voltage check. Choose **mAh display → Remaining** to see the estimated charge left.

A zero start or a difference over 20 percentage points without a counter drop uses the lower estimate and the 70/50% start warnings. A yellow start can be accepted while disarmed. Red cannot. With consumption already recorded, differences above 10 through 20 points require **SMART REVIEW**. At 10 points or less, the check completes automatically.

With valid voltage, the estimate can resume after loss of current or mAh if the counter holds or advances. A falling counter can still trigger **SMART BLOCKED**. Open **Accept battery...** for guidance. See [Smart Fuel](Configuration.md#smart-fuel) for start conditions and reconnecting the pack.

### Consumed mAh

`remaining percent = 100 × (capacity - consumed mAh) / capacity`

The displayed result is limited to 0 through 100 percent. With **Consumed mAh**,
VoltDeck first checks the counter against a stable, low-current voltage reference.
The check needs 10 seconds of valid readings within a 0.20 V range for the whole
pack. Current must be nonnegative and within the check limit. The limit scales
at 0.15 C (`3 × capacity / 20000 A`), with **Battery → Idle current floor** (**Advanced settings**)
selectable from 0.30 to 1.50 A in 0.10 A steps and an overall 1.50 A cap.
The effective limit is `min(1.50, max(selected floor, 3 × capacity / 20000))` A.
With the default 0.30 A floor, 450 mAh allows 0.30 A, 2500 mAh allows 0.375 A
and 4000 mAh allows 0.60 A. The floor also applies to Smart Fuel.
A changed floor requires a fresh ten-second check while retaining consumption,
reset protection, timers, sessions and counts. ARM does not gate this check, and there is no separate
waiting period after an interrupted window.
Until the pack is checked, remaining charge shows **--**. Differences above
10 and no more than 20 percentage points require explicit confirmation; larger
differences stay blocked. The larger difference against the window's lowest
and highest voltage decides the result. See [the illustrated pack check](Configuration.md#check-before-showing-remaining-charge)
for its measurement conditions and the LiFe confirmation.
Reset the consumption counter when connecting a new or recharged battery.
An incorrect pack capacity or a counter left over from a previous pack
makes this percentage incorrect.

With **Consumed mAh**, acceptance lasts for the battery connection; voltage sag
during flight does not repeat the comparison. A long pack-telemetry loss or a radio restart requires
a new check. If consumption unexpectedly falls, remaining charge becomes unknown
and explicit counter acceptance is required after checking the battery and reading.
**Accept battery...** shows progress, remaining blockers and whether
the counter estimate is higher or lower than the voltage reference. It does
not reset the sensor.

Check that the pack is fully charged before every flight. Compare reported
consumption with charger refill over several flights and follow any supported
ESC calibration procedure. A passed check does not guarantee a landing reserve.

A percent telemetry source or an approximate voltage estimate can be
selected instead. Voltage under load is not a direct measurement of
remaining battery charge. Missing readings are shown as dashes.
The optional remaining-mAh display retains its own counter-reset guard with
either method; accepting it requires a valid ARM OFF indication and does not
change the main percentage. See the configuration guide for the readings required.

## Alerts

All alerts are on in a new setup, and an upgrade keeps an alert you turned off. **Battery reserve** sets both the low-battery sound and the battery colors. **Low RX voltage alert** sounds at or below **RX voltage limit**. The default of 4.5 V suits a 5 V supply, so set it for your own receiver supply. See [Alerts](Configuration.md#3-alerts). Keep the radio's own telemetry alarms.

## RPM, power and cell voltage

Measured RPM requires an appropriate telemetry source.
KV multiplied by live pack voltage is a speed potential estimate, not
measured shaft RPM. Propeller load and other losses are not automatically
known; any correction factor must come from measurements.

Electrical input power is pack voltage multiplied by current.
Average cell voltage is pack voltage divided by the configured cell count;
it cannot identify an individual weak cell.

## Model settings and backups

Settings and flight counts are saved separately for each model. Keep the model,
widget settings and flight-counter files together in your backup when updating
or moving to another SD card. Last-flight graphs and statistics are cleared
when the radio restarts or you switch to another model. VoltDeck loads only for
models that use it and is released again when you switch to a model without it.

## Model image

Runtime images are chosen by the user; none are required by the widget.
The Ultimate AMR picture is optional example artwork. See [NOTICE](../NOTICE.md)
for its terms of use.
290 x 191 pixels is the widget's preferred image size. The aspect ratio is
preserved. A picture can have at most 160,000 pixels: in FrSky Suite's Image
manager, set Output size to 480 x 320 or 480 x 272, not the 800 x 480 that may
be marked Recommended. See [Appearance](Configuration.md#1-appearance) for the formats.

## Flight log limitations

Choose **Flight log** in Home. Open **Diagnostics** with the bottom-right button,
also available when the log is empty. Turn the wheel right to select the button,
then short-press, or touch it directly. **RTN** returns from the log or diagnostics
to Dashboard; close any open menu first. Another RTN uses ETHOS's normal navigation.
The background stays still while Home is open, for up to 30 seconds; telemetry,
alerts and logging continue. See [Widget actions](Configuration.md#widget-actions).

Flight detection uses configured arm/throttle conditions, a minimum
duration and a high-throttle interval. An optional airborne gate can improve
filtering. A long armed bench test can still qualify without a suitable gate.

One connected-pack session can count at most once. Motor disarming or disabling
the airborne gate pauses qualification/flight time, without clearing the count
latch, statistics or RF history. Valid pack voltage returning before the loss
delay resumes that same session. Only continuous missing/invalid/non-positive
pack voltage for **Pack loss delay** ends it (default 10 s, configurable 3-120 s under **Advanced settings**).

An extended telemetry loss can look like a battery disconnect, and a swap shorter
than the configured delay cannot reliably be detected. Increase the delay, for
example to 30 s, where needed. Logging must remain enabled to detect pack changes;
battery changes while logging is disabled or the radio is off are not observed.

The last qualified log remains visible after aircraft power-off and while a new
candidate qualifies. The new candidate replaces it only on successful qualification.
Qualification and flight time exclude pauses caused by disarming, a closed
airborne gate or missing pack voltage; graph elapsed time includes them.
A radio restart or model switch clears these statistics and graphs.

RF graph colors are visual thresholds, not changes to the radio's alarms.

Graphs retain brief signal drops and show gaps when readings are missing.
Live traces can take a few seconds to update.

### Automatic flight-log view

In **Flight log**, enable **Auto-open log** (default Off) and set **Extra log
delay** (default 5 s, range 0-120 s). This is additional time after **Pack loss
delay**, not a replacement for it. With 10 s + 5 s, the log opens about 15 s
after continuous loss of valid pack voltage. Zero extra delay opens it when
the qualified session ends.

Only a newly completed qualified flight triggers the change. Missing telemetry
at startup, short outages and rejected bench candidates do not. Returning valid
pack voltage, changing model, disabling logging/auto-open, preview, opening
configuration or manually choosing a view cancels a pending change. It happens
once per completed flight; returning to Dashboard will not reopen the same log.
This changes the view inside VoltDeck, not the radio's active main page.

## RF sources and profiles

The selected source's name and unit remain visible without a live
reading. RF accepts only dB and %. Flight graphs may use separate sources
and pin source/name/unit at flight start. Frequency labels do not identify
the protocol.

RF signal profiles: ACCESS/TD/TW uses RSSI 35/32 dB; ACCST uses 45/42 dB;
Custom uses independent limits per slot. VFR presets use 95% early quality
and 50% low. The 95% marker is a widget visual choice, not a native alarm
default. See [FrSky telemetry documentation](https://ethos-doc.frsky-rc.com/model-setup/telemetry/).

Editing a custom limit selects Custom. Native alarms are untouched.

The airborne gate is optional when set to **---**. **Always On** keeps this
gate open for logging but prevents Smart Fuel from checking the pack. Leave
the field unassigned when unused. A valid arm condition is still required, together with the configured
voltage, throttle and qualification-time conditions.
