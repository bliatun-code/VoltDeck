# Changelog

## 2026.12-v3 - 2026-12-26

- Choose every telemetry sensor in one place, Sensor setup. **Suggest** and **Remap** fill the same fields, and their suggestions are saved only when you confirm.
- Low-battery sound is on by default, also with Smart Fuel and voltage estimates. **Battery reserve** can be set from 1 to 90% and also sets the battery colors.
- New alert for low receiver voltage, on by default at 4.5 V. Set **RX voltage limit** for your receiver supply.
- Fixed a Lua error when saving suggested sensors with Advanced settings on.
- Some menu names have changed. **Battery type** is now **Chemistry**, **RF signals** is **RF limits**, **RF graph 1/2** is **Log RF1/RF2** and **Reset counter** is **Reset flight count**.
- Existing models keep their sensors and settings. The update turns on **Alert on estimate**. A changed reserve or RX limit, or **Alert on estimate** or **Low RX voltage alert** turned off, is saved as VD11. 2026.12-v2 cannot read that format. See [backup and rollback](docs/Configuration.md#backup-and-rollback).

## 2026.12-v2 - 2026-12-20

- On custom backgrounds, Deck now draws the battery outline and terminal with or without a model picture.
- Peak markers are visible again for RPM and power in Deck and for RPM in Digital.
- On ETHOS 1.6.8, light custom backgrounds now use dark text and markers.

## 2026.12-v1 - 2026-12-20

- New setups use Smart Fuel for LiPo and LiHV packs. Choose battery type, capacity and cell count on first use. Saved selections are preserved.
- Smart Fuel combines an idle voltage check with consumed mAh and gives adjustable start warnings. It can resume after current or consumption telemetry drops out while pack voltage stays available.
- Review sensor status, remap existing links after rediscovery and restore matching source selections from a per-model copy.
- Deck has a larger charge readout and a reserve marker with the picture hidden. Digital can show peak power in the lower row. Flight log adds time and current at minimum voltage.
- Back up the model and scripts before upgrading. Earlier versions cannot read the new VD9 and VD10 settings. See [backup and rollback](docs/Configuration.md#backup-and-rollback).

## 2026.11-v3 - 2026-11-13

- Opening the widget menu or one of its dialogs no longer keeps VoltDeck in memory after you switch to a model without it.
- Settings, sensors, menus and flight counts are unchanged.

## 2026.11-v2 - 2026-11-13

- VoltDeck loads only for models that use it and frees its memory when you switch to another model. The flight count stays saved; last-flight statistics and graphs are cleared at the switch.
- Configure widget opens with the everyday settings. Turn on **Advanced settings** and reopen Configure to change tuning, RF limits and alert sounds.
- The menu item **Accept battery counter...** is now called **Accept battery...**.
- Less background work while another screen is shown. Settings, sensors and flight counts are unchanged.
- The package now has two Lua files: `main.lua` loads `deck.lua`. Copy both for manual installation.

## 2026.11-v1 - 2026-11-04

- Sensor setup finds suitable sensors for empty fields. Review the suggestions and confirm before saving.
- Choose between matching sensors when more than one is available.
- Improved handling of saved sensor selections and widget changes.

## 2026.10-v11 - release, 2026-10-30

- Add Battery > Idle current floor for Consumed mAh: default 0.30 A, adjustable to 1.50 A in 0.10 A steps. Higher capacity-dependent allowances remain, capped at 1.50 A.
- Require a fresh ten-second check after a changed floor; retain consumption, counter-reset protection, timers, sessions and flight counts.
- Read existing VD5/VD6/VD7 settings and save the new field in VD8, keeping native VD4 source order. Back up model/settings before upgrading; v10 cannot read VD8.
- Retain existing voltage/telemetry checks, method-specific ARM policy, display layouts, alarms and logging.

## 2026.10-v10 - release, 2026-10-29

- Allow at least 0.30 A during the battery check, so small packs can qualify with normal receiver and servo idle current; a 450 mAh pack now allows 0.30 A.
- Retain capacity scaling at 0.15 C and the 1.5 A cap: 2500 mAh allows 0.375 A and 4000 mAh allows 0.60 A.
- Keep the 10-second voltage window, counter and cell/type checks, display layouts, source selections and saved settings unchanged.

## 2026.10-v9 - release, 2026-10-24

- Add optional Digital Power instruments under Appearance > Display style; Deck remains the default for existing and new models.
- Give Deck an instrument layout when Image source is Hidden; retain the familiar photo layout and upright batteries when a picture is selected.
- Keep the model-picture choice independent of style. Image errors and unavailable telemetry retain their instrument space.
- Require a full-screen widget area relative to the radio's LCD; show a setup notice in split areas and restore instruments when full-screen.
- Keep all eight Lower deck choices, Numeric/Retro LCD and Custom positions; Deck with Hidden image can show RPM, Watts, cell voltage and Custom together.
- Start configuration with Appearance and keep battery alerts inside Battery.
- Retain calculation methods, source selections, acceptance, sessions, logging, alarms and the current menu background hold.
- Read earlier valid model settings; keep a complete pre-upgrade backup for returning to pre-Digital releases.

## 2026.10-v8 - release, 2026-10-11

- Install and upgrade using a single ZIP through FrSky Suite Lua library or manual copying.
- Show the installed version and release information in Suite.
- Keep the background still while the Home menus are open, including during touch scrolling, with a 30-second limit. Telemetry, alerts and flight logging continue.
- Keep five Home-menu choices; open Diagnostics from the bottom-right button in Flight log, including before a flight has been logged.
- Return from Flight log and Diagnostics to Dashboard with RTN.
- Reduce drawing work and update the illustrated guides for the menus and installation.
- Settings and flight-count formats are unchanged.

## 2026.10-v7 - release, 2026-10-10

- Allow up to 0.20 V variation across the whole pack during the 10-second battery check, accommodating stepped ESC telemetry.
- Triple the low-current limit to `3 × capacity / 20000 A`, capped at 1.5 A; 4000 mAh allows 0.60 A. Avoid false rejection from native rounding at the limit.
- Remove ARM and the separate 60-second wait from the consumed-mAh pack check; flight-logging conditions remain unchanged.
- Compare consumption against both voltage-window endpoints and use the worst difference. Retain automatic acceptance through 10 percentage points, confirmation above 10 through 20, and blocking above 20; LiFe still needs manual confirmation.
- Show check progress and specific blockers, and distinguish possible overestimation from a lower counter estimate. Confirm uses the checked voltage range with valid live readings and unchanged battery setup.
- Refresh the illustrated battery-check dialogs and their English and Norwegian explanations.

## 2026.10-v6 - release, 2026-10-09

- Add a Custom source alongside lower-deck presets, with position 1–3 and an Only Custom option; Custom replaces the cell row when all three rows are occupied.
- Give average cell voltage a battery-specific scale and low/high voltage colours, retaining the existing voltage-to-percentage calculation.
- Rename HV Lipo to LiHV and use its 4.35 V upper cell boundary throughout the cell display.
- Keep configuration fields inactive when the selected method or display does not use them, while preserving their saved values.
- Move setup explanations from the radio form to complete, illustrated guides in menu order, in English and Norwegian.
- Cancel a flight-counter reset if the widget, selected controls or model change during confirmation.
- Check consumed-mAh remaining against a stable low-load voltage reference before showing charge: automatically accept up to 10 percentage points difference, require confirmation above 10 through 20, and block larger differences. LiFe uses manual charge/counter confirmation.
- Require a new check after startup, long pack-telemetry loss, counter resets or battery setup changes; retain qualification during ordinary flight and voltage sag.
- Require valid live readings and the same battery setup when accepting a consumption counter.
- Renew ETHOS focus while the selected widget is visible, retaining the radio's standard menus.

## 2026.10-v5 - release, 2026-10-07

- Fix an intermittent source-name error while editing widget settings.
- Avoid a false unknown-capacity reading after switching consumption sensors.
- Cancel source and audio updates safely when the widget is closed or its settings change.

## 2026.10-v4 - release, 2026-10-06

- Add ETHOS 1.6.6 compatibility.
- Remove internal settings-file information from the radio configuration menu.
- Remove the Memory snapshot menu action.
- Simplify the installation and configuration documentation.
- Regression and render checks passed; physical-radio testing passed on ETHOS 26.1.2.

## 2026.10-v3 - release, 2026-10-05

- Physical X20RS testing of the final RC1 build passed on 2026-10-05.
- Major pre-publication hardening of the battery, flight-log and telemetry dashboard.
- Unexpected consumed-mAh decreases become unknown instead of showing a falsely full battery; safe manual acknowledgement and sustained-power-loss boundaries.
- Persistent alarm cooldowns, non-overlapping WAV playback and fair GasDeck RX/fuel scheduling.
- Strict percent units, preview/live isolation, guarded disposed/nil callbacks and bounded native text/source caches.
- Versioned checksummed per-model settings; no old scalar-settings migration. Reconfigure capacities, chemistry, limits, alarms and flight options. Source layouts and counter files retained.
- Shared final check: 252 named automated checks across both widgets; preceding native simulator run: 84 functional cases and 120 production frames, zero failures.
- GasDeck cold rendering optimized with unchanged graphics; PC simulator timings are not radio CPU guarantees.
- Release code differs from the radio-tested RC1 only in displayed version/test-status strings.
- ZIP includes scripts/VoltDeck/main.lua, INSTALL.txt, LICENSE and NOTICE.md; no bytecode, private helpers, settings, logs or model records.

## 2026.10-v2 - release, 2026-10-05

- Fix `destroy()` when called without a created widget instance, which previously raised a nil `widget` error (line 1891 in 2026.9-v2).
- Keep ordinary cleanup and flight ownership release intact; empty cleanup cannot reset the flight, counter, retained log or pending automatic view.
- Add focused lifecycle coverage and native simulator lifecycle probes alongside the existing transition tests.
- The complete 2026.10-v2 update passed testing on the physical X20RS on 2026-10-05.
- Include optional Auto-open log and Extra log delay introduced in 2026.9-v2; defaults remain Off and 5 s.
- All 53 focused Lua regression cases and 25 native ETHOS simulator cases passed; the native suite also passed after restart.
- Publish VoltDeck-2026.10-v2.zip with Lua source, installation instructions, license and notices. No compiled bytecode or private fixtures are bundled.

## 2026.9-v2 - development, included in 2026.10-v2, 2026-10-04

- Add optional per-model Auto-open log, default Off.
- Add Extra log delay: 5 s by default, adjustable 0-120 s after Pack loss delay completes a qualified session.
- Cancel pending navigation when pack voltage returns or the user changes view/settings, disables logging or switches model.
- Keep each auto-open one-shot and preserve the existing count, retained log and RF history.
- Read both 2026.8 and earlier checked settings with new options defaulted safely.
- Add focused regression and private native-simulator transition coverage; no synthetic fixture is distributed.
- Leave released VoltDeck-2026.8-v2.zip and its physical-test confirmation unchanged.
- Automatic opening passed physical-radio testing on 2026-10-04; the separately observed cleanup error is addressed in 2026.10-v2.

## 2026.8-v2 - first public release, 2026-10-02
Physical X20RS/model testing passed on 2026-10-02.
All 11 native ETHOS simulator transition stages and 14 focused Lua regression
cases also passed with synthetic inputs. This is not universal compatibility
or safety certification. The released Lua is unchanged from the tested build.

- Publish the named VoltDeck-2026.8-v2.zip installation package.
- Refresh the illustrated guides, RF examples and pack-session transition images.
- Replace pending physical-test statements for the current version.

- Motor ARM and optional airborne gates pause, rather than terminate, a pack session.
- Resume the same qualification progress, count latch, peaks and RF history after rearming.
- End a session only after continuously missing valid pack voltage for Pack loss delay.
- Rename End delay to Pack loss delay; retain checked settings, saved delay and counter format.
- Retain/display the last qualified log through aircraft power-off and the next qualification.
- Replace the previous log only when the next flight qualifies; logs remain RAM-only.
- Distinguish paused, pack-loss waiting and completed states in status/diagnostics.
- Keep 180 history points per record and existing bounded RF drawing work; at most one
  previous qualified record and one current candidate are retained.

The entries below describe historical development status at the time.
Later release validation is recorded in the dated release entries above.

## 2026.7-v2 - development, 2026-10-02
No release or tag. Physical-radio confirmation of these fixes is pending.

- Normalize CATEGORY_NONE sources: an optional airborne gate selected as --- passes.
- Handle CATEGORY_ALWAYS_ON without interpreting its numeric value as an OFF switch.
- Retain arm, voltage, duration and high-throttle qualification requirements.
- Name RF readings and graph traces from sources; retain % for inactive VFR.
- Add independent ACCESS/TD/TW, ACCST and Custom visual profiles for each RF slot.
- Label the 95% early / 50% low VFR visual profile separately from native alarms.
- Preserve existing checked model settings and thresholds as Custom during migration.
- Pin RF graph sources and labels per flight; retain bounded drawing/history budgets.
- Refresh synthetic simulator screenshots and illustrated guides.

## 2026.6-v2 - development, 2026-10-02
No release or tag. Physical-radio validation is still pending.

- Add read-only Flight diagnostics with raw/normalized throttle values.
- Show arm, airborne and pack-voltage gates and qualification progress.
- Identify blocking flight-count conditions and counter storage errors.
- Clarify raw endpoints versus channel-monitor percentages.
- Keep saved settings, source assignments and flight qualification rules unchanged.

## 2026.5-v2 - development, 2026-10-02
No release or tag. Physical-radio confirmation of RF optimization is pending.

- Move RF geometry preparation out of paint into bounded wakeup slices.
- Draw at most 48 minimum-preserving time bins per RF channel.
- Retain the 180-point history, missing-data gaps, flight statistics and counter format.
- Cache integer drawing primitives; release graph buffers when the log closes.
- Refresh synthetic RSSI/VFR examples using 180 input points per channel.
- Battery calculations, source assignments and native radio alarms are unchanged.

## 2026.4-v2 - development, 2026-10-02
Not a tagged or published release. Physical X20RS/model testing is in progress.

- Publish readable Lua under the VoltDeck folder and widget key.
- Modern full-screen dashboard; theme, black and custom backgrounds.
- Consumed-mAh battery calculation and optional alternative methods.
- Selectable low-battery WAV and repeat interval.
- Numeric/retro LCD lower deck with RPM, Watts, cell voltage or custom source.
- Measured and explicitly labelled KV-estimated RPM.
- Checked per-model settings, optional flight counter and bounded RF history.
- Illustrated configuration examples with synthetic simulator values.

The internal v1 snapshot is an archive, not a separately supported release.
