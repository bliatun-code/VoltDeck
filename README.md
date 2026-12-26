# VoltDeck
A full-screen battery and power dashboard for electric models on FrSky ETHOS. This guide covers ETHOS 26.2.1 and the manual source fields on 1.6.8.

**VoltDeck 2026.12-v3** · Suite 26.12.3

[Download VoltDeck-2026.12-v3.zip](https://github.com/bliatun-code/VoltDeck/releases/download/voltdeck-2026.12-v3/VoltDeck-2026.12-v3.zip) | [Release notes](https://github.com/bliatun-code/VoltDeck/releases/tag/voltdeck-2026.12-v3)

<table>
<tr>
<td><img src="docs/images/native-voltdeck-deck-photo.png" alt="Deck / model picture" width="400"><br><b>Deck / model picture</b></td>
<td><img src="docs/images/native-voltdeck-deck-hidden.png" alt="Deck / Hidden" width="400"><br><b>Deck / Hidden</b></td>
</tr>
<tr>
<td><img src="docs/images/native-voltdeck-digital-photo.png" alt="Digital Power / model picture" width="400"><br><b>Digital Power / model picture</b></td>
<td><img src="docs/images/native-voltdeck-digital-hidden.png" alt="Digital Power / Hidden" width="400"><br><b>Digital Power / Hidden</b></td>
</tr>
<tr>
<td><img src="docs/images/native-voltdeck-custom-theme.png" alt="Battery outline and peak markers on a dark background" width="400"><br><b>Deck / dark Custom background</b></td>
<td><img src="docs/images/voltdeck-custom-frame.png" alt="Battery at 81% with a dark outline and terminal on a white background" width="400"><br><b>Deck / light Custom background</b></td>
</tr>
</table>

The [screenshots](docs/images/README.md) come from the X20RS-EU simulator running ETHOS 26.2.1. The telemetry values are examples.

[Full display gallery and sensor setups](docs/Display-gallery.md) |
[Norsk visningsgalleri](docs/Visningsgalleri-norsk.md) |
[Illustrated configuration guide](docs/Configuration.md) |
[Norsk veiledning](docs/Konfigurasjon-norsk.md) |
[Installation and usage](docs/VoltDeck.md) |
[Lua source](scripts/VoltDeck/deck.lua)

The example model is an Ultimate AMR 60 with a 6S 3300 mAh LiPo, measured RPM and ESC temperature.

## Getting started with Smart Fuel

New setups use **Smart Fuel**. Saved models keep their selected method. Open **Configure widget → Battery** and fill in **Chemistry**, **Capacity** and **Cells**. These fields start blank.

1. For a LiPo or LiHV pack, open **Sensor setup** and select **Pack voltage**, **Current** and **Consumed mAh** from that same battery. Set **mAh display → Remaining** to see the estimated charge left.
2. Select **Arm switch** under **Flight log** so you can accept a yellow start. Disarm, keep the motor stopped and wait for **CHECKING PACK** to finish its ten-second check.
3. With a zero counter or a large mismatch, the lower estimate sets the starting level. At 50–69% a single repeating beep asks you to check the pack. **Accept battery... → Confirm** silences it without changing the charge. Below 50%, the double beep cannot be silenced by acceptance.

See [Smart Fuel](docs/Configuration.md#smart-fuel) for thresholds, counter checks and reconnection.

## Display style and model picture

**Deck** pairs a vertical charge gauge with pack voltage, current and mAh. Hiding the picture also shows your battery reserve. **Digital** puts input power and current first. A repeated power row can show the peak and scale.

With **Background → Custom**, the battery outline, terminal and peak markers switch between light and dark for contrast. Digital uses a horizontal charge bar.

Choose **Image source → Selected model**, **Image file** or **Hidden** independently of style. Hidden gives the picture area to the instruments. If an image fails to load, its area shows the error.

Changing style or image does not change calculation methods, telemetry sources, units, alerts, acceptance or flight logging. Inactive fields retain their saved values.

**Full screen:** The widget area must fill the radio's complete LCD, including on radios with a lower resolution. A split area shows **Full screen required**; choose a full-screen area to restore the instruments. **Screen size unavailable** means the LCD dimensions could not be read; the app retries automatically. Selected sources and settings are retained.

## Choose your lower deck

<table>
<tr>
<td><img src="docs/images/native-voltdeck-lower-2-retro.png" alt="Retro LCD measured RPM"><br><b>Retro LCD RPM</b><br>The bar shows 8300 rpm. The white line marks the peak of 9300 rpm.</td>
<td><img src="docs/images/native-voltdeck-lower-6-retro.png" alt="Retro LCD RPM and Watts"><br><b>RPM + Watts</b><br>Measured speed beside calculated electrical input power.</td>
</tr>
<tr>
<td><img src="docs/images/native-voltdeck-lower-7-retro.png" alt="RPM Watts and average cell voltage"><br><b>Three values</b><br>RPM, Watts and average cell voltage.</td>
<td><img src="docs/images/flight-log-vfr.png" alt="Illustrative flight summary and VFR graphs"><br><b>Flight summary</b><br>Peaks, duration and bounded RF history.</td>
</tr>
<tr>
<td><img src="docs/images/native-voltdeck-custom-position-3.png" alt="RPM Watts and Custom temperature"><br><b>Custom alongside RPM + Watts</b><br>Add a numeric sensor and choose its position.</td>
<td><img src="docs/images/native-voltdeck-lower-4-numeric.png" alt="Average cell voltage"><br><b>Cell voltage</b><br>The 6S pack reads 22.8 V, averaging 3.80 V per cell.</td>
</tr>
</table>

## Highlights

- Deck and Digital display styles, with an independent model-picture choice.
- Active model name and optional reuse of its selected model picture.
- Radio theme, black or user-selected background and accent colors.
- Smart Fuel, checked consumption, sensor percentage or a live voltage estimate.
- Alerts for low battery and low receiver voltage are on from the start, with limits you can change.
- Adjustable Smart Fuel start warnings.
- Measured RPM, a labelled KV estimate, Watts, average cell voltage or custom telemetry.
- Numeric values or Retro LCD meters. Deck with the picture hidden can show RPM, watts, cell voltage and Custom together.
- Custom telemetry alongside a preset, with a choice of positions 1, 2 or 3.
- Optional per-model flight counter, last-flight RF graphs and the time and current at minimum pack voltage.
- Optional automatic flight-log opening after sustained pack-voltage loss.
- Source-named RSSI/VFR readings, correct inactive units and per-slot visual profiles.
- Uses native ETHOS fonts and your selected model picture.
- Configure opens with the everyday settings; **Advanced settings** shows the tuning fields.
- Loads only for models that use VoltDeck and is released again when you switch to a model without it.

## Sensor setup

Discover sensors in ETHOS first. **Configure widget → Sensor setup** is the one place where you choose every telemetry sensor. **Suggest** fills empty fields, and **Remap** also replaces links after a new sensor discovery. Suggestions are saved only when you confirm. You can also [recover matching sources](docs/Configuration.md#recovering-sensor-links) from a per-model backup when the entire source list is empty.

<table>
<tr>
<td><img src="docs/images/voltdeck-setup-sensors.png" alt="Sensor setup with the ESC sensors chosen" width="400"><br><b>Sensor setup</b></td>
<td><img src="docs/images/voltdeck-setup-alert.png" alt="Alerts with battery reserve and RX voltage limit" width="400"><br><b>Alerts</b></td>
</tr>
</table>

## Alerts

All alerts are on in a new setup. VoltDeck sounds at your **Battery reserve**, normally 30%, and when the receiver voltage falls to **RX voltage limit**, normally 4.5 V. Set the voltage limit for your own receiver supply before flying. See [Alerts](docs/Configuration.md#3-alerts).

## Install VoltDeck

**Before upgrading**, back up your ETHOS models and the complete `/scripts/` folder. New settings can be unreadable in earlier versions. See [backup and rollback](docs/Configuration.md#backup-and-rollback).

Download [VoltDeck-2026.12-v3.zip](https://github.com/bliatun-code/VoltDeck/releases/download/voltdeck-2026.12-v3/VoltDeck-2026.12-v3.zip) from the release assets. Use one of these installation methods.

- In **FrSky Suite → Lua library → Install Lua Scripts**, select the unopened ZIP and click **Install scripts**.
- For manual installation, extract all six files into `/scripts/VoltDeck/`. Both `main.lua` and `deck.lua` are required.

Restart ETHOS. Select **VoltDeck** in a full-screen widget area on first use. Check **2026.12-v3** at the top of **Configure widget**. Suite shows **26.12.3**. If the installed version still looks old, reopen **Lua library** and see [installation troubleshooting](docs/VoltDeck.md#installation).

## Pack sessions and last flight

Motor disarming pauses qualification/flight time but retains the same pack
session, its statistics and RF history. Rearming does not count another flight.
Only continuous loss of valid positive pack voltage for **Pack loss delay**
ends the session (default 10 s; adjustable 3-120 s under **Advanced settings**).

The last qualified log stays visible after disconnecting the aircraft and while
the next flight is qualifying. It is replaced only when that next flight qualifies.
These logs stay in RAM; a radio restart or a switch to another model clears them. The flight count stays saved. RF graphs include motor pauses;
the flight-time figure only accumulates while all qualification gates pass.
An extended telemetry loss can resemble a disconnected battery; choose a longer
delay, for example 30 s, if needed.

![Last qualified log remains while the next flight qualifies](docs/images/flight-next-qualifying.png)

The previous flight log remains visible while the next flight qualifies.
[See all four transitions](docs/Configuration.md#illustrated-pack-session-transitions).

Open **Flight log** from the five-choice Home menu. Its bottom-right **Diagnostics**
button shows the logging conditions, even with no recorded flight. **RTN** returns
from either view to Dashboard. See the [menu walkthrough](docs/Configuration.md#widget-actions).

### Optional automatic flight log

Enable **Auto-open log** under **Flight log** (default Off), then set
**Extra log delay** under **Advanced settings** (default 5 s, range 0-120 s). This additional delay starts
after **Pack loss delay** completes a qualified session. Returning pack voltage
or a manual view/settings change cancels pending navigation.
See the [configuration guide](docs/Configuration.md#automatic-flight-log-view).

## RF names and visual profiles

Names follow the selected source, for example **RSSI 2.4G** or **VFR 900M**.
Dashboard and flight-log sources can differ. Choose a preset for your protocol
or set custom visual limits. Graphs retain brief signal drops and show gaps
when readings are missing.
See the [RF explanation](docs/Configuration.md#vfr-graphs-instead-of-rssi).

## Safety and compatibility

Keep native telemetry alarms, failsafe and pre-flight checks enabled.
An armed bench run can still qualify as a flight; use an appropriate airborne
gate when possible. The widget's graph colors do not configure radio alarms.
Check the sources and settings on your own model when using other radio or
firmware combinations.

## License

VoltDeck is available under [MIT](LICENSE). The example artwork has separate
terms described in [NOTICE](NOTICE.md).

## Deck family

| App | Best suited to | Main instruments |
| --- | --- | --- |
| [VoltDeck](https://github.com/bliatun-code/VoltDeck) | Electric powered models | Flight-pack capacity, current, electrical power and motor telemetry. |
| [GasDeck](https://github.com/bliatun-code/GasDeck) | Gasoline powered models | Receiver batteries, engine RPM, temperatures and fuel. |
| [SoarDeck](https://github.com/bliatun-code/SoarDeck) | Sailplanes and motor gliders | Altitude, vario, history and motor-battery capacity when applicable. |

Each project has its own repository, illustrated guides and releases.
