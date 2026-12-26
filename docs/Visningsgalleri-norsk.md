# VoltDeck — visninger og sensoroppsett

[Home](../README.md) | [English](Display-gallery.md) | [Oppsett](Konfigurasjon-norsk.md)

[Skjermbildene](images/README.md) er fra X20RS-EU-simulatoren med ETHOS 26.2.1. Målingene er eksempler.

## Deck og Digital, med og uten bilde

<table>
<tr>
<td><a href="images/native-voltdeck-deck-photo.png"><img src="images/native-voltdeck-deck-photo.png" alt="Deck / modellbilde" width="400"></a><br><b>Deck / modellbilde</b></td>
<td><a href="images/native-voltdeck-deck-hidden.png"><img src="images/native-voltdeck-deck-hidden.png" alt="Deck / Hidden" width="400"></a><br><b>Deck / Hidden</b></td>
</tr>
<tr>
<td><a href="images/native-voltdeck-digital-photo.png"><img src="images/native-voltdeck-digital-photo.png" alt="Digital / modellbilde" width="400"></a><br><b>Digital / modellbilde</b></td>
<td><a href="images/native-voltdeck-digital-hidden.png"><img src="images/native-voltdeck-digital-hidden.png" alt="Digital / Hidden" width="400"></a><br><b>Digital / Hidden</b></td>
</tr>
</table>

Velg **Appearance > Display style = Deck / Digital** og deretter **Image source = Image file / Selected model / Hidden**. Bildene her bruker Image file. Selected model gir samme bildeflate med bildet som er valgt i ETHOS-modellen. Bare eksplisitt Hidden omfordeler plassen; en bildefeil gjør ikke det. Deck er standard. Bilde- og stilvalg endrer ingen kilde eller beregningsmetode.

Deck viser gjenværende lading ved siden av den stående batterimåleren. Med **Hidden** vises også batterireserven, her 30 %. Digital viser effekt og strøm øverst. Når effekten allerede vises i hovedfeltet, kan raden nederst vise toppeffekt og skala.

## Valgene i programmet

Åpne widgetmenyen og velg **Configure widget > Appearance**. **Display style** og **Image source** er separate valg. Velg sensorene som faktisk er oppdaget på egen radio, i **Sensor setup**; illustrasjonsdataene tilordner ingen sensorer automatisk.

<table>
<tr>
<td><img src="images/native-voltdeck-style-choices.png" alt="Display style: Deck / Digital"><br><b>Display style</b></td>
<td><img src="images/native-voltdeck-image-choices.png" alt="Image source: Selected model / Image file / Hidden"><br><b>Image source</b></td>
</tr>
</table>

Hovedbildene bruker **Lower deck > Show = RPM + W + cell**, **Meter style = Retro LCD**, **Custom value = ESC-temperatur** i Sensor setup, **Custom label = ESC TEMP**, **Custom position = 3**, **Custom min/max = 0/150**, **Decimals (-1 auto) = 0**, **Remaining from = Consumed mAh**, **mAh display = Remaining** og **RPM value = Measured RPM**. **RPM scale = Manual**, **RPM max = 12000** og **Watt max = 1500**. Kjemi og kapasitet er oppgitt nedenfor. Med modellbilde/Digital bruker Custom én av de tre plassene; Deck + Hidden viser også cellefeltet. Custom min/max, Decimals, RPM scale, RPM max og Watt max ligger under **Advanced settings**.

## Modell, verdier og telemetri

De fire hovedbildene viser en **Ultimate AMR 60**, en elektrisk dobbeltdekker med **6S LiPo på 3300 mAh**. Ved 22,8 V og 24,5 A viser telleren 620 mAh brukt. Det gir 2680 mAh igjen, eller 81 %. Motoren går med 8300 rpm, og temperaturen i ESC-en er 57 °C.

| Rolle i programmet | Telemetri i eksemplet | Aktuelt oppsett |
| --- | --- | --- |
| Pack voltage | Batterispenning — V | Kompatibel ESC-telemetri, UniSens-E eller spennings-/strømsensor |
| Pack current | Motorstrøm — A | Kompatibel ESC, UniSens-E eller FAS-strømsensor |
| Consumed mAh | Akkumulert batteriforbruk — mAh | ESC/UniSens-E eller ETHOS Consumption beregnet fra strøm |
| RPM | Korrigert mekanisk motor-/propellturtall — rpm | ESC eller kompatibel RPM-sensor; poltall/utveksling korrigeres i telemetrikjeden |
| Custom | ESC-temperatur — °C | ESC-ens temperaturkanal; dette er ikke motor- eller sylindertemperatur |
| RX / TX | Mottaker-/senderspenning — V | Mottaker og radio |
| RF1 / RF2 | VFR 2.4G / VFR 900M — % | To faktisk oppdagede RF-kilder |
| Flight time | ETHOS-timer — s | Valgt modelltimer |

**559 W** er elektrisk inngangseffekt, 22,8 × 24,5. Det er ikke akseleffekt. **3,80 V** er gjennomsnittlig cellevolt, 22,8 / 6; det er ikke laveste enkeltcelle.

Prosentmetoden trenger en ekte kilde for gjenværende ladning i **%**. Spenningsestimat trenger batteriets **V**, batteritype og celletall. Det separate feltet for gjenværende mAh trenger fortsatt pålitelig forbrukt **mAh** og kapasitet med begge disse metodene. Metodeeksemplene viser bevisst ulike prosenter; dette er ingen nøyaktighetssammenligning.

Aktuelle oppsett er [FrSky FAS100 ADV](https://frskyna.com/products/frsky-adv-fas100-current-sensor) for spenning/strøm og [SM UniSens-E](https://www.sm-modellbau.de/UniSens-E) for elektrisk motortelemetri. En V/A-sensor gir ikke automatisk en mAh-teller: bruk en faktisk teller eller [ETHOS Consumption](https://ethos-doc.frsky-rc.com/model-setup/telemetry/#consumption-sensor). Kontroller den aktuelle FrSky-utgangen og enhetene for sensoren og fastvaren. Kildenavnene er eksempler, ikke en automatisk sensortilordning.

## Lower deck

I Deck viser **Numeric** tall, mens **Retro LCD** legger til liggende søyler. De hvite strekene markerer høyeste turtall og effekt. Når **Lower deck → Show** står på **Hidden**, er målerne skjult og de to bildene blir like. Digital bruker segmenterte målere med Retro LCD.

| Lower deck | Nødvendige målinger |
| --- | --- |
| Only Custom | En tallkilde med riktig enhet |
| RPM | Målt mekanisk turtall eller valgt KV-estimat |
| Watts | Batterispenning og motorstrøm |
| Cell volts | Batterispenning og antall seriekoblede celler |
| Voltage estimate | Batterispenning, batteritype og celletall |
| RPM + Watts | Turtall, batterispenning og motorstrøm |
| RPM + W + cell | Turtall, batterispenning, motorstrøm og celletall |
| Hidden | Målerne er skjult. Batterikontroll, logging og varsling bruker fortsatt de valgte kildene. |

### Numeric

<details>
<summary>Only Custom / Numeric</summary>

![Only Custom / Numeric](images/native-voltdeck-lower-1-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Only Custom** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 3**.

</details>

<details>
<summary>RPM / Numeric</summary>

![RPM / Numeric](images/native-voltdeck-lower-2-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Watts / Numeric</summary>

![Watts / Numeric](images/native-voltdeck-lower-3-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Watts** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Cell volts / Numeric</summary>

![Cell volts / Numeric](images/native-voltdeck-lower-4-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Cell volts** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Voltage estimate / Numeric</summary>

![Voltage estimate / Numeric](images/native-voltdeck-lower-5-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Voltage estimate** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>RPM + Watts / Numeric</summary>

![RPM + Watts / Numeric](images/native-voltdeck-lower-6-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + Watts** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>RPM + W + cell / Numeric</summary>

![RPM + W + cell / Numeric](images/native-voltdeck-lower-7-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Hidden / Numeric</summary>

![Hidden / Numeric](images/native-voltdeck-lower-8-numeric.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Hidden** · **Meter style = Numeric** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

### Retro LCD

<details>
<summary>Only Custom / Retro LCD</summary>

![Only Custom / Retro LCD](images/native-voltdeck-lower-1-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Only Custom** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 3**.

</details>

<details>
<summary>RPM / Retro LCD</summary>

![RPM / Retro LCD](images/native-voltdeck-lower-2-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Watts / Retro LCD</summary>

![Watts / Retro LCD](images/native-voltdeck-lower-3-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Watts** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Cell volts / Retro LCD</summary>

![Cell volts / Retro LCD](images/native-voltdeck-lower-4-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Cell volts** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Voltage estimate / Retro LCD</summary>

![Voltage estimate / Retro LCD](images/native-voltdeck-lower-5-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Voltage estimate** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>RPM + Watts / Retro LCD</summary>

![RPM + Watts / Retro LCD](images/native-voltdeck-lower-6-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + Watts** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>RPM + W + cell / Retro LCD</summary>

![RPM + W + cell / Retro LCD](images/native-voltdeck-lower-7-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Hidden / Retro LCD</summary>

![Hidden / Retro LCD](images/native-voltdeck-lower-8-retro.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = Hidden** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

## Custom-plassering

De tre bildene viser **RPM + Watts** og en temperatursensor i ESC-en. Med **Custom position** flytter du 57 °C fra venstre til midten eller høyre. Med **RPM + W + cell** viser Deck alle fire felt når modellbildet er skjult. Med modellbilde eller i Digital erstatter Custom cellefeltet.

<details>
<summary>RPM + Watts + Custom / plass 1</summary>

![RPM + Watts + Custom / plass 1](images/native-voltdeck-custom-position-1.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + Watts** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 1**.

</details>

<details>
<summary>RPM + Watts + Custom / plass 2</summary>

![RPM + Watts + Custom / plass 2](images/native-voltdeck-custom-position-2.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + Watts** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 2**.

</details>

<details>
<summary>RPM + Watts + Custom / plass 3</summary>

![RPM + Watts + Custom / plass 3](images/native-voltdeck-custom-position-3.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + Watts** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 3**.

</details>

## Batterimetoder

### Smart Fuel

![Smart Fuel med anslått 60 %](images/smart-fuel-start.png)

På en ny modell velger du LiPo eller LiHV, kapasitet og antall celler. Velg spenning, strøm og forbruk fra samme batteri. I det gule **ACCEPT PACK**-eksemplet er anslaget 60 % ved tilkobling. Med standardgrensene stopper **Accept battery...** det gjentatte enkeltpipet og gjør indikatoren grønn. Anslaget beholdes. Se [oppsett av Smart Fuel](Konfigurasjon-norsk.md#smart-fuel).

### Andre metoder

Se på prosenttallet til høyre. **Consumed mAh** gir 81 %, **Percent sensor** melder 78 % og **Voltage estimate** gir 56 % under belastning. Feltet for gjenværende kapasitet viser 2680 mAh i alle tre bildene fordi det bruker samme forbruksteller.

<details>
<summary>Consumed mAh</summary>

![Consumed mAh](images/native-voltdeck-battery-method-1.png)

**Display style = Digital** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Prosent fra sensor</summary>

![Prosent fra sensor](images/native-voltdeck-battery-method-2.png)

**Display style = Digital** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Percent sensor** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Voltage estimate</summary>

![Voltage estimate](images/native-voltdeck-battery-method-3.png)

**Display style = Digital** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Voltage estimate** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

## mAh

Med **mAh display** veksler du mellom **CAPACITY LEFT** på 2680 mAh og **CONSUMED** på 620 mAh. Batterimåleren viser 81 % i begge tilfeller.

<details>
<summary>Gjenværende mAh</summary>

![Gjenværende mAh](images/native-voltdeck-remaining-capacity.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 3**.

</details>

<details>
<summary>Consumed mAh</summary>

![Consumed mAh](images/native-voltdeck-consumed-capacity.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Consumed** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 3**.

</details>

## RPM

<details>
<summary>Beregnet turtall fra KV og spenning</summary>

![Beregnet turtall fra KV og spenning](images/native-voltdeck-kv-estimate.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = KV x volts (est.)** · **Motor KV = 500** · **Estimate factor = 90%** (**Advanced settings**).

</details>

<details>
<summary>Målt mekanisk turtall</summary>

![Målt mekanisk turtall](images/native-voltdeck-measured-rpm.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

## Tema og farger

<details>
<summary>Radio theme</summary>

![Radio theme](images/native-voltdeck-radio-theme.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Background = Radio theme**.

</details>

<details>
<summary>Egen bakgrunns- og aksentfarge</summary>

![Egen bakgrunns- og aksentfarge](images/native-voltdeck-custom-theme.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Background = Custom**.

På mørk bakgrunn blir batterirammen, polen og strekene for toppverdiene lyse.

</details>

<details>
<summary>Lys bakgrunn med modellbilde</summary>

![Batteri på 81 % med mørk ramme og pol på hvit bakgrunn](images/voltdeck-custom-frame.png)

**Display style = Deck** · **Background = Custom** · **Image source = Selected model**.

Strekene under modellbildet viser høyeste turtall (9 300 o/min) og effekt (872 W). Akkurat nå er turtallet 8 300 o/min og effekten 559 W.

</details>

## Manglende data og varsling

Ved telemetribortfall viser skjermen **NO PACK VOLTAGE** og streker i feltene som mangler data. De registrerte toppverdiene vises fortsatt. Det andre bildet viser **LOW BATTERY** ved 22 %, med 726 mAh igjen av 3300 mAh. Det tredje viser **LOW RX VOLTAGE** når mottakeren får 4,4 V og grensen er 4,5 V.

<details>
<summary>Valgte kilder er utilgjengelige</summary>

![Valgte kilder er utilgjengelige](images/native-voltdeck-missing-telemetry.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM** · **Custom = ESC-temperatur (°C)** · **Custom position = 3**.

</details>

<details>
<summary>Lavt batterinivå</summary>

![Lavt batterinivå](images/native-voltdeck-low-battery.png)

**Display style = Deck** · **Image source = Hidden** · **Lower deck > Show = RPM + W + cell** · **Meter style = Retro LCD** · **Remaining from = Consumed mAh** · **mAh display = Remaining** · **RPM value = Measured RPM**.

</details>

<details>
<summary>Lav mottakerspenning</summary>

![Lav mottakerspenning, 4,4 V](images/low-rx-voltage.png)

**Display style = Deck** · **Image source = Image file** · **Lower deck > Show = RPM + Watts** · **Low RX voltage alert = ON** · **RX voltage limit = 4,5 V**.

</details>

## Øvrige valg og kildeavhengigheter

Dette galleriet dekker de ulike visningsvalgene; det er ikke alle kombinasjoner av egendefinerte farger, sensornavn og tallverdier. **Radio theme / Black / Custom**, egen aksentfarge og valgfri font kan tilpasses uavhengig. La Font file (**Advanced settings**) være tom for native ETHOS-fonter. Fullskjerm betyr hele LCD-flaten til radioen, også ved lavere oppløsning.

**Chemistry** kan være **LiPo / LiHV / Li-ion / LiFe**. RPM-skala kan være manuell eller følge motor-KV og batteriet; KV-estimat er merket og er ikke en måling. Egne metergrenser, rød sone, Custom-enhet/desimaler, RF-profiler, alarmer og flylogg er beskrevet i oppsettsguiden.

Grå felt beholder verdiene sine. En kilde kan fortsatt være nødvendig for beregning, alarm eller logg når et instrument er skjult. Manglende måling vises som ukjent, ikke null eller fullt. Behold ekte Synthetic preview-varsel og slå Preview av ved vanlig bruk. Se [oppsettsguiden](Konfigurasjon-norsk.md) for full feltreferanse og [NOTICE](../NOTICE.md) for modellbilder.
