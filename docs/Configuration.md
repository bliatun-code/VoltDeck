# VoltDeck: illustrated configuration guide

[Display gallery: Deck and Digital with/without a picture, settings and telemetry sources](Display-gallery.md)

[Home](../README.md) | [Installation](../README.md#install-voltdeck) | [Norsk](Konfigurasjon-norsk.md)

Use the [VoltDeck-2026.12-v3.zip release package](https://github.com/bliatun-code/VoltDeck/releases/download/voltdeck-2026.12-v3/VoltDeck-2026.12-v3.zip). Back up first, then open **FrSky Suite → Lua library → Install Lua Scripts** and select the ZIP. Restart ETHOS. Check **2026.12-v3** in **Configure widget**. Suite shows **26.12.3**.

## Backup and rollback

Before upgrading, save the ETHOS models and the **entire** `/scripts/` folder, including the loose `.cfg` and `.dat` files. Keep a list of the original filenames. Leave the configured widget in place. Existing battery methods, sources and flight counts are retained.

| Stored settings | Format |
| --- | --- |
| Complete setup with a previous method and standard start thresholds | VD8 |
| Smart Fuel or an incomplete battery setup with standard thresholds | VD9 |
| Custom Smart warning or Smart critical | VD10 |
| A changed **Battery reserve** or **RX voltage limit**, or **Alert on estimate** or **Low RX voltage alert** turned off | VD11 |

VoltDeck reads VD5 through VD11. An unchanged setup can still be read by 2026.12-v2. With VD11, 2026.12-v2 shows a settings error and leaves the files untouched. November releases cannot read VD9 or later. The older 2026.10-v10 release also cannot read VD8. The native VD4 source fields keep their order. Model settings use `vc3*.cfg`, source copies use `vs*.cfg` and flight counts use `.dat`.

To roll back, archive the current state separately. Reinstall the earlier app and restore the model and its scripts from the same backup before starting it. Match the exact original files for each model, including whether each a/b pair had zero, one or two files. An extra newer file can block the older reader. Preserve other models’ files and keep the original checksums.

## First use

On first installation, select **VoltDeck** in a full-screen widget area.
Open **Configure widget** from the widget menu and follow the groups below in their radio-menu order.
Settings and source selections belong to the active model.

After a page or model change, the first short press may select the widget and
the next opens its menu. See [Widget actions](#widget-actions) for Home-menu
navigation, Diagnostics and RTN.

Grey fields are inactive for the current method or display. Their saved values
remain available when you change back. **Sensor setup** lists the telemetry
sensors with a suitable unit. Switches and throttle use ETHOS's normal source
list; check the source type as well as its name.

The [screenshots](images/README.md) come from the X20RS-EU simulator running ETHOS 26.2.1. The readings are examples. Use the tables to match each field to a sensor on your model.

Choose a full-screen area if **Full screen required** appears. The widget retries automatically if it shows **Screen size unavailable**.

<table>
<tr>
<td><img src="images/native-voltdeck-widget-menu.png" alt="VoltDeck widget menu"><br><b>Widget menu</b></td>
<td><img src="images/native-voltdeck-appearance.png" alt="VoltDeck Appearance"><br><b>Appearance</b></td>
</tr>
</table>

## Advanced settings

**Configure widget** opens with the everyday settings. Turn on **Advanced settings** at the top and reopen Configure to show tuning fields such as thresholds, delays, scales and alert sounds. Hidden fields keep their values and continue to work. The switch returns to OFF after a restart. Fields marked **(Advanced settings)** below appear only when it is on.

## Sensor setup

Choose every telemetry sensor here, once. Run sensor discovery in **ETHOS → Telemetry** first. If you need a calculated mAh source, create **Consumption** from the pack current there. Switches, throttle, methods and limits stay with the function they belong to.

<table>
<tr><td><img src="images/voltdeck-setup-sensors.png" alt="Pack voltage, current, consumption, RPM and receiver voltage in Sensor setup"><br><b>Battery, motor and receiver</b></td><td><img src="images/voltdeck-setup-sensors-more.png" alt="RF, custom value, flight timer and log RF in Sensor setup"><br><b>RF, custom value and timer</b></td></tr>
</table>

In this example the ESC measures voltage, current, consumption, RPM and temperature for the same pack. Select the corresponding sensors for your model.

| Field, in menu order | Required measurement and use |
|---|---|
| Pack voltage | Total drive-pack voltage in **V**; **mV** is converted to V. Used by the dashboard, Watts, average cell voltage, voltage/KV estimates and pack-session detection. |
| Current | Drive-pack current in **A**; **mA** is converted to A. Used by the dashboard, calculated Watts, flight maximum current and the initial pack check. |
| Consumed mAh | Accumulated consumption since the pack was charged, in **mAh**; **Ah** is converted to mAh. Used by the mAh display and consumption-based remaining capacity. Remains active with every battery method. |
| Battery % | Remaining charge in **%**, from 0 to 100. Active only with **Remaining from = Percent sensor**. |
| RPM | Measured mechanical speed in rpm. Used by Smart Fuel, the measured RPM display and the flight log. If selected, RPM must be zero during the Smart Fuel check. |
| RX1 voltage | First receiver supply in **V** or **mV**. Also watched by **Low RX voltage alert**. |
| RX2 voltage | Second receiver supply in **V** or **mV**, if fitted. Watched by the same alert. |
| RF1 (RSSI / VFR) | RSSI in **dB**, or VFR/link quality in **%**, for the first dashboard slot. |
| RF2 (RSSI / VFR) | The same for the second dashboard slot. |
| TX voltage | Transmitter voltage in **V** or **mV**. Leave blank to use the radio's own battery source. |
| Custom value | Any suitable numeric source for the [lower deck](#5-lower-deck). Its unit comes from the source. Choose **---** to remove the extra reading. |
| Flight timer | An ETHOS timer, reported in seconds. This dashboard timer is separate from the flight log's accumulated qualifying time. |
| Log RF1 (Advanced settings) | Optional RSSI **dB** or VFR **%** source for the first flight graph; blank uses **RF1**. Active when logging is On. |
| Log RF2 (Advanced settings) | Same for the second flight graph; blank uses **RF2**. |
| All source types (Advanced settings) | Opens the ordinary source list for every field, for example for a Lua source or an analog input. Applies when Configure reopens. |

A sensor you pick by hand is saved at once. Choose **---** to remove a link. Grey fields belong to another method and keep their sensor. Changing a pack input or the Smart Fuel RPM source starts a fresh battery check.

On ETHOS 1.6.8 the page has ordinary source fields. Pick each sensor yourself. **Suggest** and **Remap** need ETHOS 26.2.

### Check the sensors in use

The line under **Find sensors** checks the links in use when the form opens. **Check 2 | RX1 voltage - missing** means that two fields need attention and names the first. **No missing sensors.** means that nothing was found.

| Status | What to do |
| --- | --- |
| missing | No sensor is chosen for a field in use. Choose one. |
| unavailable | ETHOS no longer lists the sensor and the field shows **---**. Choose again or use **Remap**. |
| offline / stale | The sensor sends nothing, or its last reading is older than three seconds. Turn the model on and reopen the form. |
| wrong unit / telemetry required | The source does not fit the field or the battery method. Choose another sensor. |

### Suggest sensors on a new model

**Suggest** fills empty fields. It never replaces a sensor that ETHOS still lists, even if it is offline. In this example VoltDeck suggests five sensors. Several sensors fit **RF1**, so you choose that one yourself. Your model may have different sensor names and counts, and unused fields can stay empty.

<table>
<tr><td><img src="images/sensor-setup-menu.png" alt="Sensor setup below Advanced settings"><br><b>1. Open Sensor setup</b></td><td><img src="images/sensor-setup-scan.png" alt="Five sensors suggested, with RF1 left to choose"><br><b>2. Press Suggest and check each name</b></td></tr>
<tr><td><img src="images/sensor-setup-choices.png" alt="RSSI and VFR choices for RF1 on 2.4 GHz and 900 MHz"><br><b>3. Choose RF1. It is saved at once</b></td><td><img src="images/sensor-setup-confirm.png" alt="Dialog asking whether to save five suggested sensors"><br><b>4. Apply... → Use suggestions</b></td></tr>
</table>

Suggestions show in the fields right away, but they are **not saved until you confirm**. If a match is wrong, choose another sensor in that field first. **Clear** drops the suggestions. Look for **Suggestions saved.**

### Remap after a new sensor discovery

**Remap** also reviews existing links. Turn the model on first. It replaces sensors that are gone and can swap two sensors in one step.

![Remap with two replacements waiting for Apply](images/sensor-remap.png)

Here two old sensors are gone and **Remap** has found their replacements. Check the names, choose **Apply...** and read the counts. **Apply changes** saves them and **Cancel** leaves the saved links untouched. Look for **Sensor links updated.** The battery method stays the same.

Verify switches and throttle separately after a new discovery.

### Units and missing readings

Prefer sensors with the correct ETHOS unit. With **All source types**, a raw
numeric voltage, current, consumption or RPM source must already supply V, A,
mAh or rpm respectively; its text label does not rescale the value. For
**Battery %**, a raw source
must explicitly carry a `%` unit label and contain a valid 0–100 value.
RF sources require ETHOS's actual dB or % unit; a raw source's text label is not sufficient.
The initial pack check requires actual ETHOS V/mV and A/mA units. Raw voltage
and current sources remain usable for their ordinary displays but cannot
qualify **Consumed mAh** remaining charge.

Missing or rejected telemetry shows **--**. It does not mean zero consumption
or a full pack. An inactive selected RF source keeps its name and unit; unsupported
RF units are rejected. The radio battery and timer may remain available while
model telemetry is absent.

![Unavailable model telemetry](images/native-voltdeck-missing-telemetry.png)

Smart Fuel requires telemetry sensors reporting V or mV, A or mA and mAh or Ah. Readings must be at most three seconds old.

### Recovering sensor links

With one VoltDeck widget on the model, the app saves alternating source copies under `/scripts/`. If the entire source block is empty, **Source backup → Review... → Restore** can recover matching sources. Check every restored field. Unmatched or individually cleared fields stay empty. No battery approvals or flight history are restored. If **Source backup not updated** appears, check storage before changing models.

## 1. Appearance

<table>
<tr>
<td><img src="images/native-voltdeck-style-choices.png" alt="Display style: Deck / Digital"><br><b>Display style</b></td>
<td><img src="images/native-voltdeck-image-choices.png" alt="Image source: Selected model / Image file / Hidden"><br><b>Image source</b></td>
</tr>
</table>

| Field | What it changes |
|---|---|
| Display style | **Deck** or **Digital**; Digital shows **Instrument focus: Power** as information. |
| Background | **Radio theme** follows ETHOS colors; **Black** uses a black background; **Custom** uses your background color. |
| Background color | Active with **Custom**. |
| Accent color | Active with **Black** or **Custom**. **Radio theme** supplies its own accent. |
| Font file (Advanced settings) | Optional font path. Leave blank for native ETHOS fonts. |
| Image source | **Selected model** reuses the model picture; **Image file** selects a separate picture; **Hidden** removes it. |
| Image file | Active with **Image file**. Choose an image from `/bitmaps/models`. |

**Deck** is the default. It shows a vertical battery gauge, charge percentage and check status. **Hidden** also shows your battery reserve. **Digital** puts power and current first. When live watts are already shown, the lower power row can show peak power and scale. Saved styles are retained.

Choose **Background → Custom** and set **Background color**. Pick a color that keeps green, yellow and red readings easy to see. On a light background, the battery outline, terminal and peak markers turn dark. Digital uses a horizontal charge bar.

![Battery at 81% with a dark outline and terminal on a white background](images/voltdeck-custom-frame.png)

The two ticks below the model show peak motor speed (9,300 rpm) and power (872 W). The live readings are 8,300 rpm and 559 W.

**Image source** is independent in both styles: **Selected model**, **Image file** or **Hidden**. Hidden gives the picture area to larger readings. In Deck, a selected model picture keeps the familiar composition. A failed image keeps its area and shows the error; missing telemetry also retains instrument positions.

Changing style or image does not change calculation methods, telemetry sources, units, alerts, acceptance or flight logging. Inactive fields retain their saved values.

The picture can be a BMP file from FrSky Suite's Image manager or an ordinary
**8-bit RGB or RGBA PNG**. The limit is 160,000 pixels. In Image manager, set
**Output size** to **480 × 320** or **480 × 272**. The **800 × 480** size, which
may be marked Recommended there, is over the limit, and the picture area then
shows "Max 160k pixels; try 290x191".

**290 × 191** fits the picture area exactly; a larger picture does not look
sharper. Aspect ratio is preserved. To keep an 800 × 480 picture as the model
picture in ETHOS, save a smaller copy and select it with
**Image source = Image file**. Indexed/palette and 16-bit-channel PNGs are
unsupported. Transparency lets the chosen background show through.

The example [Ultimate AMR artwork](images/ultimate-amr.png) is 290 × 191;
see [NOTICE](../NOTICE.md) for its terms.

## 2. Battery

![Battery settings](images/voltdeck-setup-battery.png)

On first use, choose **Chemistry**, **Capacity** and **Cells**. These fields start blank. Until all three are set, VoltDeck shows **SET UP BATTERY** instead of charge. Existing models keep their battery settings.

| Field | What to select |
| --- | --- |
| Remaining from | **Smart Fuel** is the default. **Consumed mAh** subtracts checked consumption from capacity. **Percent sensor** follows a remaining-charge source. **Voltage estimate** follows live pack voltage and varies with load. |
| Idle current floor (Advanced settings) | Applies to Smart Fuel and Consumed mAh. Default 0.30 A, adjustable to 1.50 A in steps of 0.10 A. Changing it restarts the check. |
| Chemistry | Match the pack. Smart Fuel supports **LiPo** and **LiHV**. Choose another method for Li-ion or LiFe. |
| Capacity | Nominal pack capacity in mAh. |
| Cells | Series cell count, 1S to 16S. |
| mAh display | **Consumed** shows the sensor reading. **Remaining** shows the Smart Fuel estimate or, for other methods, capacity minus trusted consumption. |
| Smart warning / Smart critical (Advanced settings) | Start thresholds, normally 70% and 50%. Warning allows 2–100%, critical 1–99%. Adjusting one can move the other to keep critical lower. |

### Smart Fuel

| Battery method | Start thresholds in Advanced settings |
| --- | --- |
| ![Battery method](images/voltdeck-setup-battery-method.png) | ![Start thresholds in Advanced settings](images/voltdeck-setup-smart-limits.png) |

In [Sensor setup](#sensor-setup), select **Pack voltage**, **Current** and **Consumed mAh** from the same pack. Under **Flight log**, choose the actual **Arm switch** for manual acceptance, even when logging is off.

1. Disarm and stop the motor. If configured, **Airborne gate** must be off, throttle at most 5% and measured RPM zero. Check any unavailable input named on screen.
2. Wait for **CHECKING PACK** to complete ten seconds of low current and stable voltage. Whole-pack variation may be at most 0.20 V. The [idle current limit](#check-before-showing-remaining-charge) is the same as for Consumed mAh. **HIGH CURRENT** or **VOLT UNSTABLE** restarts the check.
3. Smart Fuel compares the counter estimate with the voltage estimates at both ends of this window. The larger difference determines the action. VoltDeck takes the lower of two values for the starting charge. One comes from the lowest measured voltage. The other is capacity minus recorded consumption.

| Start reading | Action after the check |
| --- | --- |
| First measured consumption is 0 mAh | Show the estimate and apply the start warnings below. A missing reading is unknown. |
| Consumption already recorded, difference up to 10 percentage points | Show the estimate automatically. |
| Above 10 through 20 points | **SMART REVIEW**. Check pack, sources and mAh, then choose **Accept battery...** to review and confirm. |
| Above 20 points, without a counter drop | Automatically use the lower estimate and apply the same start warnings as for zero mAh. Check that the three sensors belong to this pack. |

For example, a 3300 mAh LiPo at 3.863 V per cell gives a voltage estimate of 60%. If the meter already shows 100 mAh, Smart Fuel starts at 1980 mAh. At 200 mAh on the meter, 1880 mAh remain. The first 100 mAh are counted only once. The estimate depends on temperature, load and rest time.

![Smart Fuel at 60% with a yellow start warning](images/smart-fuel-start.png)

| Default starting level | Main indicator and start sound |
| --- | --- |
| 70% or higher | Green and quiet. |
| 50–69% | Yellow **ACCEPT PACK** and one beep about every five seconds. Check the pack, then use **Accept battery... → Confirm** while disarmed and idle. The indicator turns green and the start beeps stop. The estimate is unchanged. |
| Below 50% | Red **LOW START** with a repeating double beep. Acceptance is disabled. |

These warnings apply at the starts identified above. Discharging through a start threshold does not trigger them. A yellow pack that has fallen below critical can no longer be accepted. Your **Battery reserve**, normally 30%, takes priority. Its sound needs both **Low battery alert** and **Alert on estimate**, which are on by default. See [Alerts](#3-alerts).

### If telemetry drops out

- Missing voltage, current or mAh temporarily hides the estimate. **NO CURRENT** and **NO mAh** identify missing measurements. With continuous pack voltage and a counter that holds or advances, an established estimate resumes even after a long current or mAh outage. A brief loss of all signals also preserves the reference.
- After **Pack loss delay** without valid pack voltage above 1 V (default 10 s), Smart Fuel checks the pack again. The delay starts at **NO VOLTAGE**. A counter still showing its old value may return to zero once within three seconds of complete idle readings. Restarting, changing battery method or sources, or pausing widget updates for the full delay also requires a fresh check. A brief battery swap may go undetected.
- If the counter goes backwards without a qualifying disconnect, inspect **COUNTER RESET** via **Accept battery...**. Above 20 points of disagreement, **SMART BLOCKED** prevents acceptance. Check the mAh source on the ground. Disconnect the pack, wait through the full delay from **NO VOLTAGE**, then reconnect and allow another idle check.

### Other battery methods

With **Consumed mAh**, a checked 2500 mAh pack with 650 mAh consumed has 1850 mAh remaining, or 74%. Reset the sensor for a new or recharged pack. VoltDeck never resets it.

With **Percent sensor** or **Voltage estimate**, the optional **mAh display → Remaining** still requires a consumption sensor. If the counter falls, use **Accept battery...** after checking the battery. Acceptance requires a valid ARM source set to OFF, a valid mAh reading and live voltage if a pack voltage source is selected. The main percentage continues to follow the chosen method.

If your ESC starts at **0 mAh** each time the model is powered on, that reading
does not include earlier flights on the same pack. For multiple flights without
charging, use an accumulated consumption source that retains those earlier
readings. A calculated ETHOS sensor can be used; check its reset settings and
verify that switching the model off and on preserves its total. Reset it only
for a new or recharged pack.

### Check before showing remaining charge

With **Remaining from = Consumed mAh**, radio start or detected pack loss
shows **CHECKING PACK**, **-- %** and empty battery segments until the readings
are checked. The remaining-mAh display is also unknown during this check;
**Consumed** can still show the sensor's reading. The check applies at every
consumption level, not just when the counter is near zero.

Let the pack settle. VoltDeck needs valid pack
voltage, current and consumed mAh, followed by **10 seconds of stable low-current
readings**. Current must be nonnegative and within the check limit. The effective limit is
`min(1.50 A, max(Idle current floor, 3 × capacity_mAh / 20000))`.
**Idle current floor** defaults to **0.30 A** and is adjustable from **0.30 to 1.50 A**
in **0.10 A** steps. The existing capacity allowance is **0.15 C**. At the default,
**450 mAh allows 0.30 A**, **2500 mAh allows 0.375 A**, **3000 mAh allows 0.450 A**
and **4000 mAh allows 0.60 A**. A larger capacity allowance still applies when it exceeds
the selected floor. Changing the floor immediately discards the previous check window and any
old confirmation, then requires a fresh ten-second check. Consumption, counter-reset protection,
timers and flight counts are retained. Zero current is also valid.
The highest and lowest voltage may differ by at most **0.20 V for the whole
pack**, not per cell. Higher current, missing readings or a wider voltage range
starts the window again. There is no separate waiting period. **Arm switch**
does not gate this pack check; it still controls flight logging.

The check compares the counter's remaining percentage with a coarse voltage
reference for the selected type. It checks possible overestimation against the
window's **lowest voltage** and underestimation against its **highest voltage**.
The larger difference determines the result, measured in **percentage points**.
The dialog rounds the difference up to the next 0.1 point; subtracting its two
rounded percentages can therefore give a result 0.1 point lower.

| Difference | Result |
|---|---|
| 10 percentage points or less | Automatically accepted; the calculated percentage and battery segments appear. |
| More than 10, up to and including 20 points | **CHECK PACK/COUNTER** appears in orange on Deck and red on Digital. Remaining charge stays unknown. Check the pack and sensor, then use **Accept battery...** to review both percentages and the difference before confirming. |
| More than 20 points | Remaining charge stays unknown. Correct the charge, battery settings or consumption reading; the menu cannot bypass this limit. |

**Accept battery...** shows what is holding up the check, including
missing or unsuitable sources, measured current versus its limit, voltage
variation or progress through the 10-second window. A higher counter estimate
warns of possible overestimation; a lower one asks you to check consumption,
capacity and sensor calibration. Confirmation uses the checked voltage range,
so variation within that range does not require an identical frozen reading.
Live telemetry and the battery setup must still be valid when you confirm.

For **LiFe**, voltage cannot provide a dependable percentage comparison.
After the same low-current check, inspect actual charge, capacity and consumed
mAh and confirm through **Accept battery...**. There is no calculated
voltage percentage or difference to approve for this type.

Acceptance belongs to that battery connection. During flight, VoltDeck uses
the counter without repeating the voltage comparison, so voltage sag does not
revoke acceptance. A consumption-counter reset still needs explicit acceptance.
Continuous loss of **Pack voltage** for **Pack loss delay**, including loss of
all model telemetry, requires a new check. Radio restart or changes to battery
sources, capacity, cells or type also check again. Returning after an extended
pause in the widget's battery readings can require a new check as well. A
shorter gap preserves acceptance, but missing live voltage or consumption still
shows unknown charge.

This is a plausibility check at stable low load, not a measurement of fully
relaxed charge. Its separate references use [ST's 4.20 V and 4.35 V OCV
tables](https://github.com/st-sw/STC3115GenericDriver/blob/master/Docs/Config/STC3115%20OCV%20curve%20-%20default%20register%20values.pdf)
for LiPo/Li-ion and LiHV respectively. Temperature, age, the individual pack
and residual load affect the result. The **Voltage estimate** display retains
its existing scale, including **3.57 V = 30%** for LiPo; it is not the reference
used by this check.

**CHECK CELLS/TYPE** means the highest voltage in the check exceeds the selected
battery type's full cell voltage by more than 0.15 V/cell. Correct
**Cells**, **Chemistry** or the voltage source; counter acceptance cannot
dismiss this warning. Total voltage cannot determine the correct cell count.

Check the pack and sensor before accepting a counter. **Do not accept 0 mAh on a
partly used pack**: restore the correct accumulated reading, fit a charged pack,
or select **Voltage estimate** and allow for its limitations. This check cannot
recover missing consumption or validate an incorrect current source.
**Check that the pack is fully charged before every flight.** Compare reported
consumed mAh with the amount the charger puts back over several flights,
returning to the same charge endpoint. Investigate a consistent difference and
follow the ESC manufacturer's calibration instructions if supported; for example,
[Scorpion Tribunus II provides Current Sensitivity Gain](https://www.scorpionsystem.com/files/download/Tribunus%20II%20Instructions%20-%20220922.pdf).
A passed check does not guarantee a particular reserve at landing.

<table>
<tr>
<td><img src="images/battery-checking.png" alt="Battery qualification in progress"><br><b>Checking pack</b><br>Remaining charge stays unknown during the stable low-load check.</td>
<td><img src="images/battery-manual-confirm.png" alt="Confirmation with a 14 percentage-point difference"><br><b>Manual confirmation</b><br>The counter shows 64% and the voltage reference gives 50%. Check the pack before confirming the 14-point difference.</td>
</tr>
<tr>
<td><img src="images/battery-counter-check.png" alt="Consumption-counter warning"><br><b>Check pack/counter</b><br>Charge stays unknown for this 6S LiPo at 22.9 V, 303 mAh and 0 A.</td>
<td><img src="images/battery-blocked-dialog.png" alt="Difference above 20 percentage points with only a Close button"><br><b>Above 20 percentage points</b><br>The difference is 38.4 percentage points. Only Close is available.</td>
</tr>
<tr>
<td colspan="2"><img src="images/battery-cells-check.png" width="400" alt="Cell-count or battery-type warning"><br><b>Check cells/type</b><br>With 5S selected, 25.2 V would mean 5.04 V per cell. Check the cell count and chemistry.</td>
</tr>
</table>

## 3. Alerts

All alerts are on in a new setup. An upgrade keeps an alert you turned off. **Alert on estimate** is turned on once for older setups.

<table>
<tr><td><img src="images/voltdeck-setup-alert.png" alt="Low battery alert, battery reserve and low RX voltage alert"><br><b>Alerts</b></td><td><img src="images/voltdeck-setup-alert-more.png" alt="Repeat interval, audio folder and battery WAV"><br><b>Sound choices in Advanced settings</b></td></tr>
</table>

| Field | What it does |
|---|---|
| Low battery alert | Sound at or below **Battery reserve**. Turning it off removes the sound only. Colors and **LOW BATTERY** stay. |
| Alert on estimate | Also use the sound when the charge comes from Smart Fuel or Voltage estimate. A voltage estimate must stay low for five seconds first. Smart Fuel start beeps are independent. |
| Battery reserve | 1–90%, default 30%. Also sets the [battery colors](#battery-colors): red at the reserve, orange up to 5 and yellow up to 10 points above it. |
| Low RX voltage alert | Two short beeps and **LOW RX VOLTAGE** after two seconds at or below the limit. It watches **RX1 voltage** and **RX2 voltage**. Turning it off removes both sound and text. |
| RX voltage limit | 3.0–10.0 V, default 4.5 V for a 5 V supply. Set it for your receiver supply. |
| Repeat interval (Advanced settings) | Minimum time between alerts, in seconds. |
| Audio folder (Advanced settings) | Folder for the sound picker, normally `/audio`. Change the folder, then reopen configuration before picking a file. |
| Battery WAV (Advanced settings) | Your own sound for the battery alert. Select a PCM WAV: **32 kHz, mono, 16-bit**. A missing or invalid file uses a tone. |

### Choose the RX voltage limit

| Receiver supply | Starting point |
| --- | --- |
| 5 V BEC or 4-cell NiMH | 4.5 V |
| 5-cell NiMH | 5.6 V |
| 2S LiFe, Li-ion or LiPo connected directly | Follow the battery maker's lower limit. It is well above 4.5 V. |
| 1S supply | About 3.5 V |

A live reading of 0 V counts as low. A lost sensor shows dashes and does not sound this alert. If a linked supply is not fitted, clear its field in **Sensor setup**.

![Receiver voltage at 4.4 V with LOW RX VOLTAGE](images/low-rx-voltage.png)

Repetition waits for the selected sound to finish. Brief recovery or missing
readings do not restart the waiting interval. Preview does not play alerts.
These settings do not change ETHOS's own telemetry alarms.

## 4. RF limits

**RF1** and **RF2** are chosen in [Sensor setup](#sensor-setup). All fields in this section are under **Advanced settings**. While it is off, the RF profiles, scale and thresholds keep their saved values.

![RF profile settings](images/voltdeck-setup-rf.png)

![Remaining RF thresholds](images/voltdeck-setup-rf-more.png)

| Field, in menu order | What it controls |
|---|---|
| RF1 profile (Advanced settings) | **ACCESS / TD / TW**, **ACCST** or **Custom**, for slot 1 and its flight graph. Choose the protocol, rather than relying on the sensor's frequency name. |
| RF2 profile (Advanced settings) | Same choices for slot 2 and its flight graph. |
| RSSI scale min (Advanced settings) | Lower end of the RSSI meter/graph, in dB. |
| RSSI scale max (Advanced settings) | Upper end of the RSSI meter/graph, in dB; must exceed the minimum. VFR always uses 0–100%. |
| RF1 low RSSI (Advanced settings) | Slot 1's yellow threshold in dB; active with **RF1 profile = Custom**. |
| RF1 critical RSSI (Advanced settings) | Slot 1's red threshold in dB; active with **Custom**. |
| RF1 early VFR (Advanced settings) | Slot 1's yellow threshold in %; active with **Custom**. |
| RF1 low VFR (Advanced settings) | Slot 1's red threshold in %; active with **Custom**. |
| RF2 low RSSI (Advanced settings) | Slot 2's yellow threshold in dB; active with **RF2 profile = Custom**. |
| RF2 critical RSSI (Advanced settings) | Slot 2's red threshold in dB; active with **Custom**. |
| RF2 early VFR (Advanced settings) | Slot 2's yellow threshold in %; active with **Custom**. |
| RF2 low VFR (Advanced settings) | Slot 2's red threshold in %; active with **Custom**. |

Select **Custom** before editing that slot's limits. Both dB and % limits are
available because the dashboard and graph can use different kinds of RF source.

| Profile | RSSI yellow / red | VFR yellow / red |
|---|---|---|
| ACCESS / TD / TW | ≤35 / ≤32 dB | ≤95 / ≤50% |
| ACCST | ≤45 / ≤42 dB | ≤95 / ≤50% |
| Custom | Your limits for that slot | Your limits for that slot |

These are visual thresholds. They do not configure the radio's alarms;
95% is VoltDeck's early VFR marking, not an ETHOS alarm setting.

## 5. Lower deck

![Lower-deck settings](images/voltdeck-setup-lower-deck.png)

![Remaining lower-deck settings](images/voltdeck-setup-lower-deck-more.png)

| Field | What it controls |
|---|---|
| Show | **Only Custom**, **RPM**, **Watts**, **Cell volts**, **Voltage estimate**, **RPM + Watts**, **RPM + W + cell** or **Hidden**. A selected **Custom value** appears alongside your chosen readings. |
| Meter style | **Numeric** shows the readings. **Retro LCD** adds horizontal bars on Deck and segmented meters on Digital. The setting is inactive when **Show** is **Hidden**. |
| Custom position | Active when a **Custom value** is chosen in [Sensor setup](#sensor-setup). Choose **1**, **2** or **3**, counting from the left on Deck and from the top on Digital. Positions beyond the last field place Custom last. |
| Custom label | Active when Custom is included. Leave blank to use the source name. |
| Custom min (Advanced settings) | Lower end of the custom meter; active when Custom is included with **Retro LCD**. |
| Custom max (Advanced settings) | Upper end of the custom meter; active when Custom is included with **Retro LCD**. Must exceed the minimum. |
| Decimals (-1 auto) (Advanced settings) | Active when Custom is included. **-1** uses the source's decimals; 0–3 selects a fixed number. |
| Red zone (Advanced settings) | Sets the percentage of the scale where Digital turns **Retro LCD** segments red for RPM, Watts and Custom. Cell volts and Voltage estimate use battery thresholds. |
| Watt max (Advanced settings) | Upper limit in W, active when **Watts** is included in a **Retro LCD** display. |

Watts is calculated from **Pack voltage × Current**, so no separate power sensor
is needed. It is electrical input power. Cell volts is **Pack voltage ÷ Cells**;
this average does not identify a weak individual cell. The lower-deck voltage
estimate can be shown alongside a main battery percentage based on consumption.

### Example: RPM, power and ESC temperature

Set **Show = RPM + Watts** and choose your ESC temperature sensor as **Custom value** in Sensor setup. The example uses **Custom position = 3** and a range of 0–150 °C. The limits set the meter scale only. Choose **Only Custom** to display that source alone.

| Custom position | First | Second | Third |
|---|---|---|---|
| 1 | Custom | RPM | Watts |
| 2 | RPM | Custom | Watts |
| 3 | RPM | Watts | Custom |

With **Deck + Image source = Hidden**, the selected values share the lower instrument strip. **RPM + W + cell** together with Custom shows all four values. **Custom position** 1–3 remains the placement choice, and Custom gains no new MAX reading.

Deck with a picture and Digital have up to three fields. With **RPM + W + cell**, Custom replaces the cell field. Clear Custom to restore it. **Lower deck → Show → Hidden** hides the entire strip. A selected field shows dashes during a telemetry gap.

![RPM, Watts and Custom temperature](images/native-voltdeck-custom-position-3.png)

### Cell-voltage scale and colours

**Cell volts** uses a fixed scale for the selected chemistry. The number and meter follow the average cell voltage. They turn red at or below the low boundary and above the upper boundary.

| Chemistry | Meter scale, V/cell | Low red boundary, V/cell | Upper boundary, V/cell |
|---|---|---|---|
| LiPo | 3.27–4.20 | 3.57 | 4.20 |
| LiHV | 3.37–4.35 | 3.685 | 4.35 |
| Li-ion | 2.97–4.20 | 3.36 | 4.20 |
| LiFe | 2.77–3.65 | 3.055 | 3.65 |

For LiPo, the cell value is orange above 3.57 through 3.615 V, yellow above
3.615 through 3.66 V, and green above 3.66 through 4.20 V. Other types use the
same 30/35/40% boundaries of their existing linear voltage estimate. These
boundaries do not follow **Battery reserve**. The main
battery percentage keeps its selected calculation method and rounds to a whole
percent, so its colour can differ from the cell value near a boundary.
Cell colours use the unrounded voltage: a displayed 4.20 V can be slightly
above 4.20 V and therefore red.

These are approximate display thresholds, not a measurement of actual charge.
The LiPo estimate retains **3.57 V = 30%**; load and voltage recovery affect the
reading. LiHV's upper boundary is **4.35 V**, matching
[Tattu's LiHV guidance](https://www.genstattu.com/content/instock/LiHv-Manual.pdf).
Always use the limits printed by your battery manufacturer, including for LiFe.
The displayed average cannot establish whether every individual cell is within
its limits.

![LiPo cell voltage at the low red boundary](images/cell-voltage-lipo-low.png)

![LiHV cell voltage at its full-pack boundary](images/cell-voltage-lihv-full.png)

## 6. Motor / RPM

The RPM sensor is chosen in [Sensor setup](#sensor-setup).

![Motor and RPM settings](images/voltdeck-setup-rpm.png)

| Field | What it controls |
|---|---|
| RPM value | **Measured RPM** or **KV x volts (est.)**. Active when the lower deck includes RPM. |
| Motor KV | Motor rating in rpm/V. Used by a KV estimate, the **Full-pack KV** meter scale, and the flight log's KV-potential field. Logging keeps this field active even without an RPM lower deck. |
| Estimate factor (Advanced settings) | 10–100%, active for a KV-estimated RPM display. Default 100% shows no-load potential; choose a lower factor only from measurements of your motor/propeller setup. |
| RPM scale (Advanced settings) | **Manual** or **Full-pack KV**, active for an RPM **Retro LCD** meter. The latter uses chemistry, cell count and KV to keep a fixed full-pack scale. |
| RPM max (Advanced settings) | Manual meter ceiling in rpm. Also available as the fallback when **Full-pack KV** has no valid KV value. Active only for the applicable RPM **Retro LCD** scale. |

KV × live pack voltage estimates electrical speed potential. It does not measure
shaft speed. The dashboard labels it **RPM ESTIMATE**. Its factor is separate
from the flight log's uncorrected **KV potential**.

## 7. Flight log

![Flight-log settings](images/voltdeck-setup-flight.png)

![Flight qualification and session timing](images/voltdeck-setup-flight-more.png)

![Automatic log view, flight-count reset and Preview](images/voltdeck-setup-flight-end.png)

| Field, in menu order | What it does |
|---|---|
| Enable log | Enables qualification and per-model flight counting. |
| Arm switch | Actual arm switch or logic condition. Required for logging. Must be selected and off for manual acceptance with Smart Fuel, Percent sensor or Voltage estimate. If selected, must also be off for the Smart Fuel start check. Consumed mAh checks run independently of ARM. |
| Throttle source | Actual throttle control/channel. Remains active for diagnostics when logging is Off. |
| Airborne gate | Optional. ON allows flight time to accumulate. Leave it unassigned (**---**) if unused. **Always on** permits logging but prevents the Smart Fuel start check, which requires any selected gate to be OFF. |
| Throttle low (raw) (Advanced settings) | Raw value at zero throttle, shown in **Flight diagnostics**. Default -1024. |
| Throttle high (raw) (Advanced settings) | Raw value at full throttle. Default 1024; must exceed the low endpoint. Both endpoints remain active for diagnostics. |
| Flight minimum (Advanced settings) | Minimum accumulated qualifying time; default 60 s. Active when logging is On. |
| Throttle gate (Advanced settings) | Normalized throttle threshold; default 50%. Active when logging is On. |
| High throttle time (Advanced settings) | Required accumulated time at/above the throttle gate; default 5 s. Active when logging is On. |
| Pack loss delay (Advanced settings) | Continuous absence of valid positive **Pack voltage** before a session ends; default 10 s, range 3–120 s. Always active because it also requires a new pack check and permits a new consumption-counter reading after pack loss. |
| Auto-open log | Opens the log after a qualified session ends. Active when logging is On; default Off. |
| Extra log delay (Advanced settings) | Additional wait after **Pack loss delay**; default 5 s, range 0–120 s. Active when logging and auto-open are both On. |
| Reset flight count | Active when logging is On. **Reset...** opens a confirmation. Disarm and disconnect the pack long enough to end its session first. Confirmation resets this model's count and clears its retained log. |

The graphs use **RF1** and **RF2** unless you choose **Log RF1** or **Log RF2** in [Sensor setup](#sensor-setup).

Read throttle endpoints from **Flight diagnostics**, rather than the channel
monitor's percentage. Sources may use -1024/+1024, -100/+100 or 0/100.
VoltDeck converts the selected endpoints to 0–100%; mid-stick can therefore be
50% even when the channel monitor shows 0%.

Qualification needs ARM ON, valid throttle and pack voltage, a passing airborne
gate and both time requirements. The high-throttle seconds are cumulative.
An armed bench run can qualify; an airborne condition helps filter it but does
not prove that the aircraft is flying. Disable logging for bench work that
should not count.

**PACK LOW @** shows elapsed flight time and current at the lowest recorded pack voltage. Dashes indicate a missing current reading.

### One session per battery connection

Disarming or turning the airborne gate OFF pauses qualifying time. Rearming
the same connected pack resumes its record; it can count only once.
RF history continues through those pauses, while the flight-time figure pauses.

Only continuous pack-voltage loss for **Pack loss delay** completes a session.
Returning voltage before the delay expires resumes it. Positive voltage sag
does not end it. A long telemetry outage can resemble disconnecting the pack;
a swap shorter than the delay can be missed.

The last qualified log remains visible after model shutdown and while a new
flight qualifies. A failed candidate does not replace it. Flight counts are
saved per model; last-flight statistics and graphs clear on radio restart or model switch.

### Automatic flight-log view

With **Pack loss delay = 10 s** and **Extra log delay = 5 s**, the log opens
about 15 s after continuous pack-voltage loss. Only a newly completed qualified
session triggers it. Returning voltage, changing model, disabling logging or
auto-open, preview, configuration or a manual view change cancels a pending
switch. It opens once for that flight, inside VoltDeck's current widget area.

### Flight diagnostics

Open **Flight log** from Home, then select **Diagnostics** at the bottom right.
The button is available even before a flight has been recorded. With the scroll
wheel, turn right to select it and short-press to open; turn left to clear the
selection. Touch can open the button directly. **RTN** returns to Dashboard.

Diagnostics shows live raw/normalized throttle, endpoints, ARM,
airborne gate, pack voltage and progress toward both time requirements.
Read its status banner together with the individual gates. **LOG DISABLED**
means logging is Off even if the other gates pass. Diagnostics do not change
the radio's safety functions. Keep the motor safely disabled while checking
control endpoints.

![Diagnostics button in an empty flight log](images/flight-log-empty.png)

![Flight diagnostics with no airborne source selected](images/flight-diagnostics.png)

At 75% throttle, the five-second high-throttle requirement has been met, but only 12 of 60 seconds have elapsed. In the next example, 65 seconds have elapsed with zero throttle. Both conditions must be met for the count to increase.

![Flight diagnostics with an Always on ARM source and zero throttle](images/flight-diagnostics-always-on.png)

## 8. Preview

**Synthetic preview** supplies example readings for exploring the layout. It does not
count flights, play alerts or change live consumption guards and peaks.
Turn it Off before checking your model's telemetry or accepting a counter.

Preview retains an accepted pack while real telemetry continues. Actual loss of
pack voltage lasting **Pack loss delay** during Preview requires a new check
when you return to live readings.

## Widget actions

The short-press **Home** menu contains five choices, all visible without scrolling.
While either Home menu is open, the background stays still for up to **30 seconds**.
It updates again when the menu closes or the limit expires. Telemetry, alerts and
flight logging continue throughout.

| Menu action | Result |
|---|---|
| Flight log / Dashboard | Switches between the dashboard and flight log. |
| Reset live peaks | Clears the dashboard's RPM and Watts session peaks. It does not reset the flight count or the recorded flight's maxima. |
| Accept battery... | Check status, accept a yellow [Smart Fuel](#smart-fuel) start, inspect a SMART REVIEW reading or check a counter reset. SMART BLOCKED gives reconnection guidance. [Consumed mAh](#check-before-showing-remaining-charge) has its own discrepancy limits. Acceptance leaves the sensor and flight count unchanged. |
| Configure widget | Opens the setup groups above. |
| Configure screens | Opens ETHOS's screen configuration. |

**Diagnostics** is inside Flight log. With Flight log or Diagnostics selected,
**RTN** returns to Dashboard. If a menu or dialog is open, close it with RTN first.
Another RTN on Dashboard follows ETHOS's normal navigation and can deselect the
widget. Long-press still opens ETHOS's Reset flight / Reset telemetry / Reset timers menu.

## Display examples

### RPM, Watts and average cell voltage

<table>
<tr>
<td><img src="images/native-voltdeck-lower-2-retro.png" alt="Retro LCD measured RPM"><br><b>RPM / Retro LCD</b><br>Measured RPM, Manual scale, RPM max 12000.</td>
<td><img src="images/native-voltdeck-lower-6-retro.png" alt="RPM and electrical Watts"><br><b>RPM + Watts / Retro LCD</b><br>Watt max 1500 W.</td>
</tr>
<tr>
<td><img src="images/native-voltdeck-lower-7-retro.png" alt="RPM Watts and average cell voltage"><br><b>RPM + W + cell / Retro LCD</b></td>
<td><img src="images/native-voltdeck-lower-2-numeric.png" alt="Numeric RPM"><br><b>RPM / Numeric</b></td>
</tr>
<tr>
<td><img src="images/native-voltdeck-lower-3-retro.png" alt="Standalone Watts"><br><b>Watts / Retro LCD</b></td>
<td><img src="images/native-voltdeck-lower-4-numeric.png" alt="3.80 V average cell voltage"><br><b>Cell volts / Numeric</b><br>22.8 V across six cells gives 3.80 V per cell.</td>
</tr>
</table>

The captures show 22.8 V × 24.5 A, about **559 W** electrical input power.
22.8 V ÷ 6 cells gives **3.80 V** average cell voltage.
Missing voltage/current gives dashes rather than invented power.

### Custom telemetry and KV estimate

![Custom temperature meter](images/native-voltdeck-lower-1-retro.png)

Choose **Only Custom**, a temperature source, label **ESC TEMP**, range
0–150 °C and decimals 0. The source supplies the actual temperature unit.

![KV-based estimated RPM](images/native-voltdeck-kv-estimate.png)

This example uses **RPM / Retro LCD**, **RPM value = KV x volts (est.)**, **Motor KV = 500**, **Estimate factor = 90%**, **RPM scale = Manual** and **RPM max = 12000**. At 22.8 V it gives 500 × 22.8 × 0.90 = **10260 rpm**. The factor is illustrative, not a general propeller-load correction. This is estimated speed, not a measurement.

### Battery colors

These colors apply to the ordinary charge indicator with **Battery reserve** at its normal 30%. A higher or lower reserve moves all of them by the same amount. [Smart Fuel](#smart-fuel) can apply its own start colors. The red reserve still applies.

| Remaining charge | Color |
|---|---|
| More than 40% | Green |
| More than 35%, up to 40% | Yellow |
| More than 30%, up to 35% | Orange |
| 30% or below | Red |

<table>
<tr>
<td><img src="images/battery-yellow-40.png" alt="40 percent battery"><br><b>40%: yellow</b></td>
<td><img src="images/battery-orange-35.png" alt="35 percent battery"><br><b>35%: orange</b></td>
</tr>
</table>

![30 percent battery and low-battery indication](images/battery-red-30.png)

### VFR graphs instead of RSSI

![Flight log with VFR graphs](images/flight-log-vfr.png)

**RF1/RF2** on the dashboard can show RSSI in dB while **Log RF1/RF2**
shows VFR in %. They are separate measurements. Choose graph sources before
flying: each session retains its initial sources, names and units.
Visual profiles remain adjustable. Missing data leaves gaps; brief low readings
remain visible. The live graph may lag by a few seconds.

![Inactive RF sources retain their names and units](images/rf-inactive-units.png)

![Flight log with RSSI graphs](images/flight-log-rssi.png)

The RSSI example uses **ACCST**, with 45/42 dB visual thresholds.
Its summary separates measured RPM from KV potential and shows flight duration,
maximum current/Watts, pack low/high and the model's flight count.

### Illustrated pack-session transitions

| Motor disarmed, same pack | Pack disconnected past the delay |
|---|---|
| ![Qualified session paused](images/flight-paused.png) | ![Last qualified log retained](images/flight-last-retained.png) |
| Count 3 and the existing record remain. | LAST FLIGHT LOG remains with count 3. |

| Next candidate is qualifying | Next candidate has qualified |
|---|---|
| ![Previous log during new qualification](images/flight-next-qualifying.png) | ![New qualified flight](images/flight-next-qualified.png) |
| Previous record remains; count is still 3. | Count becomes 4; the new record replaces it. |

Before flying, check the selected sources, capacity, cell count, consumption
reset, alert limits, audio and control gates for this model. Keep backups of the model and
SD-card settings, and retain the radio's own alarms and failsafe.
