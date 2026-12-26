# VoltDeck: illustrert konfigurasjonsguide

[Visningsgalleri: Deck og Digital med/uten bilde, valg og telemetrikilder](Visningsgalleri-norsk.md)

[Hjem](../README.md) | [Installasjon](../README.md#install-voltdeck) | [English](Configuration.md)

Bruk [VoltDeck-2026.12-v3.zip](https://github.com/bliatun-code/VoltDeck/releases/download/voltdeck-2026.12-v3/VoltDeck-2026.12-v3.zip). Ta sikkerhetskopi først. Velg ZIP-filen i **FrSky Suite → Lua library → Install Lua Scripts** og trykk **Install scripts**. Ved manuell installasjon pakker du ut alle seks filene i `/scripts/VoltDeck/`. Både `main.lua` og `deck.lua` må være med.

Start ETHOS på nytt. Velg VoltDeck i et felt som fyller hele skjermen. Kontroller **2026.12-v3** øverst i **Configure widget**. Suite viser **26.12.3**. Åpne **Lua library** på nytt hvis listen viser en eldre versjon. Viser widgeten fortsatt feil versjon etter omstart, fjern bare `/scripts/VoltDeck/main.luac` og start ETHOS på nytt.

## Sikkerhetskopi og tilbakeføring

Ta kopi av ETHOS-modellene og **hele** `/scripts/` før oppgradering. Ta med løse `.cfg`- og `.dat`-filer og en liste over filnavnene. Behold widgeten på modellen. Tidligere batterimetode, kilder og flyteller beholdes.

| Lagrede innstillinger | Format |
| --- | --- |
| Ferdig oppsett med en tidligere metode og vanlige startgrenser | VD8 |
| Smart Fuel eller ufullstendig batterioppsett med vanlige startgrenser | VD9 |
| Egne grenser for Smart warning eller Smart critical | VD10 |
| Endret **Battery reserve** eller **RX voltage limit**, eller **Alert on estimate** eller **Low RX voltage alert** slått av | VD11 |

VoltDeck leser VD5 til og med VD11. Et uendret oppsett kan fortsatt leses av 2026.12-v2. Med VD11 viser 2026.12-v2 en feilmelding om innstillingene og lar filene ligge urørt. Novemberutgavene kan ikke lese VD9 eller nyere. Den eldre utgaven 2026.10-v10 kan heller ikke lese VD8. Kildefeltene i modellens VD4-format beholder rekkefølgen. Modellinnstillinger ligger i `vc3*.cfg`, kildekopier i `vs*.cfg` og flytellere i `.dat`.

Ved tilbakeføring tar du først en egen kopi av dagens oppsett. Installer den eldre utgaven og gjenopprett modell og skript fra samme sikkerhetskopi før oppstart. Hvert a/b-par skal ha akkurat de samme filene som før, enten null, én eller to. En ekstra fil fra ny versjon kan sperre lesing i en eldre utgave. Bevar filene for andre modeller og de opprinnelige kontrollsummene.

## Første oppsett

Følg gruppene nedenfor i samme rekkefølge som på radioen.
Innstillinger og kildevalg tilhører den aktive modellen.

Etter side- eller modellbytte kan første korte trykk velge widgeten og neste
åpne menyen. Se [Widgetmenyen](#widgetmenyen) for Home-menyen, Diagnostics og RTN.

Grå felt er inaktive for valgt metode eller visning. Lagrede verdier beholdes
når du bytter tilbake. **Sensor setup** viser telemetrisensorene med riktig
enhet. Brytere og gass bruker den vanlige kildelisten i ETHOS; kontroller både
kildetype og navn.

[Skjermbildene](images/README.md) er fra X20RS-EU-simulatoren med ETHOS 26.2.1. Målingene er eksempler. Bruk tabellene til å velge riktige sensorer for din modell.

Velg et fullskjermsfelt ved **Full screen required**. Widgeten prøver på nytt automatisk ved **Screen size unavailable**.

<table>
<tr>
<td><img src="images/native-voltdeck-widget-menu.png" alt="VoltDecks widgetmeny"><br><b>Widgetmeny</b></td>
<td><img src="images/native-voltdeck-appearance.png" alt="VoltDeck Appearance"><br><b>Appearance</b></td>
</tr>
</table>

## Advanced settings

**Configure widget** åpner med de vanlige innstillingene. Slå på **Advanced settings** øverst og åpne Configure på nytt for å se finjusteringer som terskler, forsinkelser, skalaer og varsellyder. Skjulte felt beholder verdien og virker som før. Bryteren går tilbake til OFF etter omstart. Felt merket **(Advanced settings)** nedenfor vises bare når den er på.

## Sensor setup

Her velger du alle telemetrisensorene, én gang. Søk først etter sensorer i **ETHOS → Telemetry**. Trenger du en beregnet mAh-kilde, oppretter du **Consumption** fra pakkestrømmen der. Brytere, gass, metoder og grenser blir stående ved funksjonen de hører til.

<table>
<tr><td><img src="images/voltdeck-setup-sensors.png" alt="Pakkespenning, strøm, forbruk, turtall og mottakerspenning i Sensor setup"><br><b>Batteri, motor og mottaker</b></td><td><img src="images/voltdeck-setup-sensors-more.png" alt="RF, valgfri verdi, flytimer og RF til loggen i Sensor setup"><br><b>RF, valgfri verdi og timer</b></td></tr>
</table>

I eksemplet måler ESC-en spenning, strøm, forbruk, turtall og temperatur for samme batteri. Velg sensorene som hører til din modell.

| Felt, i menyrekkefølge | Måling og bruk |
|---|---|
| Pack voltage | Hele motorbatteriets spenning i **V**; **mV** omregnes til V. Brukes på hovedskjermen, til Watt, gjennomsnittlig cellevolt, spennings-/KV-estimat og batteriøkter. |
| Current | Motorbatteriets strøm i **A**; **mA** omregnes til A. Brukes på hovedskjermen, til Watt, høyeste strøm i flyloggen og innledende batterikontroll. |
| Consumed mAh | Akkumulert forbruk siden batteriet ble ladet, i **mAh**; **Ah** omregnes til mAh. Brukes av mAh-visning og forbruksbasert gjenværende kapasitet. Feltet er aktivt ved alle batterimetoder. |
| Battery % | Gjenværende lading i **%**, fra 0 til 100. Aktivt bare med **Remaining from = Percent sensor**. |
| RPM | Målt mekanisk turtall i rpm. Brukes av Smart Fuel, visning av målt turtall og flyloggen. Er feltet valgt, må turtallet være null under Smart Fuel-kontrollen. |
| RX1 voltage | Første mottakerforsyning i **V** eller **mV**. Overvåkes også av **Low RX voltage alert**. |
| RX2 voltage | Andre mottakerforsyning i **V** eller **mV**, dersom den finnes. Overvåkes av samme varsel. |
| RF1 (RSSI / VFR) | RSSI i **dB**, eller VFR/signalkvalitet i **%**, på første RF-plass. |
| RF2 (RSSI / VFR) | Det samme på andre RF-plass. |
| TX voltage | Senderspenning i **V** eller **mV**. Tomt felt bruker radioens egen batterikilde. |
| Custom value | En egnet tallkilde til [Lower deck](#5-lower-deck). Enheten kommer fra kilden. Velg **---** for å fjerne det ekstra feltet. |
| Flight timer | En ETHOS-timer som gir sekunder. Denne timeren på hovedskjermen er uavhengig av flyloggens opptjente kvalifiseringstid. |
| Log RF1 (Advanced settings) | Valgfri RSSI-kilde i **dB** eller VFR-kilde i **%** for den første flygrafen; tomt felt bruker **RF1**. Aktivt med logging på. |
| Log RF2 (Advanced settings) | Samme for den andre flygrafen; tomt felt bruker **RF2**. |
| All source types (Advanced settings) | Åpner den vanlige kildelisten for alle feltene, for eksempel for en Lua-kilde eller en analog inngang. Gjelder når Configure åpnes på nytt. |

En sensor du velger selv, lagres med en gang. Velg **---** for å fjerne en kobling. Grå felt hører til en annen metode og beholder sensoren. Bytte av batterikilde eller RPM-kilde i Smart Fuel utløser ny batterikontroll.

På ETHOS 1.6.8 har siden vanlige kildefelt. Velg hver sensor selv. **Suggest** og **Remap** krever ETHOS 26.2.

### Kontroller sensorene i bruk

Linjen under **Find sensors** kontrollerer koblingene som er i bruk når skjemaet åpnes. **Check 2 | RX1 voltage - missing** betyr at to felt må sjekkes, og navngir det første. **No missing sensors.** betyr at ingenting ble funnet.

| Melding | Hva du gjør |
| --- | --- |
| missing | Et felt i bruk mangler sensor. Velg en. |
| unavailable | Sensoren står ikke lenger i ETHOS-listen, og feltet viser **---**. Velg på nytt eller bruk **Remap**. |
| offline / stale | Sensoren sender ikke, eller målingen er eldre enn tre sekunder. Slå på modellen og åpne skjemaet på nytt. |
| wrong unit / telemetry required | Kilden passer ikke til feltet eller batterimetoden. Velg en annen sensor. |

### Suggest på en ny modell

**Suggest** fyller tomme felt. En sensor som fortsatt står i ETHOS-listen, blir aldri byttet ut, selv om den er frakoblet. I eksemplet foreslår VoltDeck fem sensorer. Flere sensorer passer til **RF1**, så den velger du selv. Navn og antall treff avhenger av modellen din, og felt du ikke bruker, kan stå tomme.

<table>
<tr><td><img src="images/sensor-setup-menu.png" alt="Sensor setup under Advanced settings"><br><b>1. Åpne Sensor setup</b></td><td><img src="images/sensor-setup-scan.png" alt="Fem sensorer foreslått, RF1 må velges"><br><b>2. Trykk Suggest og kontroller navnene</b></td></tr>
<tr><td><img src="images/sensor-setup-choices.png" alt="Valg for RF1 mellom RSSI og VFR på 2,4 GHz og 900 MHz"><br><b>3. Velg RF1. Den lagres med en gang</b></td><td><img src="images/sensor-setup-confirm.png" alt="Spørsmål om å lagre fem foreslåtte sensorer"><br><b>4. Apply... → Use suggestions</b></td></tr>
</table>

Forslagene vises i feltene med en gang, men **lagres ikke før du bekrefter**. Er et treff feil, velger du en annen sensor i feltet først. **Clear** fjerner forslagene. Se etter **Suggestions saved.**

### Remap etter nytt sensorsøk

**Remap** ser også på eksisterende koblinger. Slå på modellen først. Sensorer som er borte, blir erstattet, og to sensorer kan bytte plass i samme operasjon.

![Remap med to erstatninger som venter på Apply](images/sensor-remap.png)

Her er to gamle sensorer borte, og **Remap** har funnet erstatningene. Kontroller navnene, velg **Apply...** og se over antallet. **Apply changes** lagrer, og **Cancel** lar de lagrede valgene stå. Se etter **Sensor links updated.** Batterimetoden beholdes.

Kontroller brytere og gass for seg etter et nytt sensorsøk.

### Enheter og manglende målinger

Bruk helst sensorer med riktig ETHOS-enhet. Med **All source types** må rå
tallkilder for spenning, strøm, forbruk og RPM allerede gi henholdsvis V, A,
mAh og rpm; enhetsteksten skalerer ikke verdien. For **Battery %** må en rå kilde ha eksplisitt
`%`-enhetstekst og gyldig verdi fra 0 til 100.
RF-kilder må ha ETHOS-enheten dB eller %; enhetstekst på en rå kilde er ikke nok.
Den innledende batterikontrollen krever faktiske ETHOS-enheter V/mV og A/mA.
Råkilder for spenning og strøm kan fortsatt brukes til vanlig visning, men kan
ikke godkjenne gjenværende lading fra **Consumed mAh**.

Manglende eller avviste målinger vises som **--**. Det betyr ikke null forbruk
eller fullt batteri. En inaktiv valgt RF-kilde beholder navn og enhet; andre
RF-enheter avvises. Radioens batteri og timer kan fortsatt være tilgjengelige
når modelltelemetrien er borte.

![Manglende modelltelemetri](images/native-voltdeck-missing-telemetry.png)

Smart Fuel krever ferske telemetrikilder med enhetene V eller mV, A eller mA og mAh eller Ah. Verdiens alder må være høyst tre sekunder.

### Gjenopprett kildevalg

Med én VoltDeck-widget på modellen lagres kildevalg vekselvis i to filer under `/scripts/`. Er hele kildeblokken tom, kan **Source backup → Review... → Restore** hente tilbake kilder som stemmer overens. Se gjennom alle valgene. Felt uten treff og enkeltfelt du har tømt, forblir tomme. Batterigodkjenning og flyhistorikk følger ikke med. Ved **Source backup not updated** kontrollerer du lagringsplassen før modellbytte.

## 1. Appearance

<table>
<tr>
<td><img src="images/native-voltdeck-style-choices.png" alt="Display style: Deck / Digital"><br><b>Display style</b></td>
<td><img src="images/native-voltdeck-image-choices.png" alt="Image source: Selected model / Image file / Hidden"><br><b>Image source</b></td>
</tr>
</table>

| Felt | Hva det endrer |
|---|---|
| Display style | **Deck** eller **Digital**; Digital viser informasjonslinjen **Instrument focus: Power**. |
| Background | **Radio theme** følger ETHOS-fargene; **Black** gir svart bakgrunn; **Custom** bruker din bakgrunnsfarge. |
| Background color | Aktivt med **Custom**. |
| Accent color | Aktivt med **Black** eller **Custom**. **Radio theme** bruker temaets aksentfarge. |
| Font file (Advanced settings) | Valgfri fontsti. La feltet være tomt for radioens innebygde fonter. |
| Image source | **Selected model** gjenbruker modellbildet; **Image file** velger et separat bilde; **Hidden** skjuler det. |
| Image file | Aktivt med **Image file**. Velg bilde fra `/bitmaps/models`. |

**Deck** er standard og viser vertikal batterimåler, stor prosentverdi og kontrollstatus. Med **Hidden** vises også batterireserven du har valgt. **Digital** viser effekt og strøm øverst. Når effekten allerede vises der, kan den nedre raden vise toppeffekt og skala. Lagret stil beholdes.

Velg **Background → Custom** og sett **Background color**. Bruk en farge som gjør det lett å skille grønne, gule og røde verdier fra bakgrunnen. På lys bakgrunn blir batterirammen, polen og strekene for toppverdiene mørke. Digital viser batterinivået liggende.

![Batteri på 81 % med mørk ramme og pol på hvit bakgrunn](images/voltdeck-custom-frame.png)

Strekene under modellbildet viser høyeste turtall (9 300 o/min) og effekt (872 W). Akkurat nå er turtallet 8 300 o/min og effekten 559 W.

**Image source** er et eget valg i begge stiler: **Selected model**, **Image file** eller **Hidden**. Med Hidden brukes bildeplassen til større målinger. I Deck beholder et valgt modellbilde den kjente sammensetningen. En bildefeil beholder bildeplassen og viser feilen; manglende telemetri flytter heller ikke instrumentene.

Stil- og bildevalg endrer ikke beregningsmetoder, telemetrikilder, enheter, varsler, godkjenning eller flylogg. Grå felt beholder sine lagrede verdier.

Bildet kan være en BMP-fil fra Image manager i FrSky Suite eller en vanlig
**8-bit RGB- eller RGBA-PNG**. Grensen er 160 000 piksler. Velg **480 × 320**
eller **480 × 272** under **Output size** i Image manager. Størrelsen
**800 × 480**, som kan være merket Recommended der, er over grensen, og
bildefeltet viser da «Max 160k pixels; try 290x191».

**290 × 191** fyller bildefeltet nøyaktig; et større bilde blir ikke skarpere.
Sideforholdet beholdes. Vil du beholde et bilde på 800 × 480 som modellbilde i
ETHOS, lagrer du en mindre kopi og velger den med
**Image source = Image file**. Indekserte/palettbilder og PNG med 16-bit
fargekanaler støttes ikke. Gjennomsiktighet lar bakgrunnen synes gjennom.

Eksempelbildet [Ultimate AMR](images/ultimate-amr.png) er 290 × 191;
se [NOTICE](../NOTICE.md) for bruksvilkår.

## 2. Battery

![Batteriinnstillinger](images/voltdeck-setup-battery.png)

Velg **Chemistry**, **Capacity** og **Cells** ved første oppsett. Feltene er tomme fra start. VoltDeck viser **SET UP BATTERY** til du har valgt alle tre. Eksisterende modeller beholder batterivalgene.

| Felt | Hva du velger |
| --- | --- |
| Remaining from | **Smart Fuel** er standard. **Consumed mAh** trekker kontrollert forbruk fra kapasiteten. **Percent sensor** følger kilden for gjenværende prosent. **Voltage estimate** følger pakkespenningen og påvirkes av belastning. |
| Idle current floor (Advanced settings) | Gjelder Smart Fuel og Consumed mAh. Standard 0,30 A, justerbar til 1,50 A i trinn på 0,10 A. Endring starter en ny kontroll. |
| Chemistry | Velg batteritypen du bruker. Smart Fuel støtter **LiPo** og **LiHV**. Velg en annen metode for Li-ion eller LiFe. |
| Capacity | Batteriets nominelle kapasitet i mAh. |
| Cells | Antall celler i serie, fra 1S til 16S. |
| mAh display | **Consumed** viser sensorens forbruk. **Remaining** viser anslaget fra Smart Fuel eller, for andre metoder, kapasitet minus kontrollert forbruk. |
| Smart warning / Smart critical (Advanced settings) | Startgrenser, normalt 70 % og 50 %. Warning kan settes til 2–100 % og critical til 1–99 %. Når du endrer den ene grensen, kan den andre flyttes slik at critical alltid er lavest. |

### Smart Fuel

| Batterimetode | Startgrenser under Advanced settings |
| --- | --- |
| ![Batterimetode](images/voltdeck-setup-battery-method.png) | ![Startgrenser under Advanced settings](images/voltdeck-setup-smart-limits.png) |

Velg **Pack voltage**, **Current** og **Consumed mAh** fra samme batteri i [Sensor setup](#sensor-setup). Under **Flight log** velger du den faktiske **Arm switch** for manuell godkjenning, også når logging er av.

1. Avvæpn og stopp motoren. Hvis feltene er i bruk, må **Airborne gate** være av, gass være høyst 5 % og målt turtall være null. Kontroller kilder som skjermen melder at mangler.
2. Vent på at **CHECKING PACK** teller ned ti sekunder med lav strøm og stabil spenning. Hele pakken kan variere inntil 0,20 V. [Grensen for hvilestrøm](#kontroll-før-gjenværende-lading-vises) er den samme som for Consumed mAh. **HIGH CURRENT** eller **VOLT UNSTABLE** starter kontrollen på nytt.
3. Smart Fuel sammenligner tellerens anslag med beregnet lading ved laveste og høyeste spenning i perioden. Største avvik avgjør hva som skjer. VoltDeck bruker det laveste av to anslag ved start. Det ene bygger på den laveste målte spenningen. Det andre er kapasitet minus målt forbruk.

| Første måling | Etter kontrollen |
| --- | --- |
| Målt 0 mAh | Anslaget vises med startvarslene nedenfor. Manglende måling betyr ukjent forbruk. |
| Telleren har forbruk og avviket er høyst 10 prosentpoeng | Anslaget vises automatisk. |
| Over 10 til og med 20 prosentpoeng | **SMART REVIEW**. Sjekk batteriet, kildene og forbruket. Velg **Accept battery...** for å se og bekrefte anslaget. |
| Over 20 prosentpoeng uten at telleren har gått bakover | Det laveste anslaget brukes automatisk med samme startvarsler som ved 0 mAh. Kontroller at alle tre sensorene gjelder riktig batteri. |

Et LiPo-batteri på 3300 mAh ved 3,863 V per celle gir et spenningsanslag på 60 %. Med 100 mAh på telleren starter Smart Fuel på 1980 mAh. Når telleren viser 200 mAh, er 1880 mAh igjen. De første 100 mAh trekkes bare én gang. Temperatur, belastning og hviletid påvirker anslaget.

![Smart Fuel ved 60 % med gult startvarsel](images/smart-fuel-start.png)

| Startnivå ved standardgrenser | Hovedindikator og lyd ved start |
| --- | --- |
| Fra 70 % | Grønt og stille. |
| 50–69 % | Gult **ACCEPT PACK** og ett pip omtrent hvert femte sekund. Kontroller batteriet. Velg **Accept battery... → Confirm** med motoren avvæpnet og i ro. Indikatoren blir grønn og startpipet stopper. Anslaget beholdes. |
| Under 50 % | Rødt **LOW START** med gjentatt dobbeltpip. Godkjenning er sperret. |

Startvarslene gjelder ved oppstartene angitt over. Vanlig forbruk ned gjennom en startgrense utløser dem ikke. Et gult batteri som siden har falt under kritisk grense, kan ikke godkjennes. Din **Battery reserve**, normalt 30 %, har forrang. Lyden krever både **Low battery alert** og **Alert on estimate**, som er på som standard. Se [Alerts](#3-alerts).

### Ved telemetribortfall

- Manglende spenning, strøm eller mAh skjuler anslaget. **NO CURRENT** og **NO mAh** viser hvilken måling som mangler. Så lenge pakkespenningen er tilgjengelig og telleren står stille eller øker, gjenopptas et etablert anslag også etter et langt bortfall av strøm eller mAh. Et kort bortfall av alle målingene bevarer også utgangspunktet.
- Etter **Pack loss delay** uten gyldig pakkespenning over 1 V (normalt 10 s) kontrollerer Smart Fuel batteriet på nytt. Tiden regnes fra **NO VOLTAGE**. En gammel tellerverdi kan gå til null én gang innen tre sekunder fra komplette målinger i ro. Omstart, bytte av metode eller batterikilde og en pause i widgetens oppdateringer like lang som forsinkelsen gir også ny kontroll. Et raskt batteribytte kan gå ubemerket.
- Går telleren bakover uten registrert frakobling, kan du undersøke **COUNTER RESET** via **Accept battery...**. Ved avvik over 20 prosentpoeng sperrer **SMART BLOCKED** godkjenning. Kontroller mAh-kilden på bakken. Koble fra batteriet, vent hele forsinkelsen fra **NO VOLTAGE**, koble til igjen og la kontrollen fullføres i ro.

### Andre batterimetoder

Med **Consumed mAh** og et kontrollert batteri på 2500 mAh gir 650 mAh forbrukt 1850 mAh igjen, altså 74 %. Nullstill sensoren ved nytt eller oppladet batteri. VoltDeck nullstiller aldri sensoren.

Med **Percent sensor** eller **Voltage estimate** trenger du fortsatt en forbrukssensor for **mAh display → Remaining**. Faller telleren, kontroller batteriet før du bruker **Accept battery...**. Det krever en gyldig ARM-kilde som står AV, gyldig mAh-avlesning og målt spenning hvis en pakkespenningskilde er valgt. Hovedprosenten følger fortsatt valgt metode.

Hvis ESC-en starter på **0 mAh** hver gang modellen slås på, mangler avlesningen
forbruket fra tidligere turer med samme batteri. Ved flere turer uten lading
trengs en forbrukskilde som beholder dette forbruket. En kalkulert ETHOS-sensor
kan brukes; kontroller nullstillingsvalgene og prøv at totalen beholdes når
modellen slås av og på. Nullstill den bare ved nytt eller oppladet batteri.

### Kontroll før gjenværende lading vises

Med **Remaining from = Consumed mAh** viser radiooppstart eller oppdaget
batteribortfall **CHECKING PACK**, **-- %** og tomme batterisegmenter inntil
avlesningene er kontrollert. Gjenværende mAh er også ukjent under kontrollen;
**Consumed** kan fortsatt vise sensorens avlesning. Kontrollen gjelder ved alle
forbruksnivåer, ikke bare når telleren er nær null.

La batteriet stabilisere seg. VoltDeck trenger gyldig
pakkespenning, strøm og forbrukt mAh, fulgt av **10 sekunder med stabile
avlesninger ved lav strøm**. Strømmen må være minst null og innenfor grensen
for kontrollen. Effektiv grense er
`min(1,50 A; max(Idle current floor; 3 × kapasitet_mAh / 20000))`.
**Idle current floor** er normalt **0,30 A** og kan økes fra **0,30 til 1,50 A**
i trinn på **0,10 A**. Den eksisterende kapasitetsgrensen er **0,15 C**. Med standardverdien
tillater **450 mAh 0,30 A**, **2500 mAh 0,375 A**, **3000 mAh 0,450 A** og **4000 mAh 0,60 A**.
En høyere kapasitetsgrense gjelder fortsatt når den overstiger valgt minstegrense.
En verdiendring forkaster det gamle kontrollvinduet og en gammel bekreftelse straks, og krever
en ny ti-sekunderskontroll. Forbruk, tellerreset-vern, tidtakere og flyteller beholdes.
Null strøm er også gyldig. Forskjellen mellom høyeste og laveste spenning kan være høyst
**0,20 V for hele pakken**, ikke per celle. Høyere strøm, manglende avlesninger
eller større spenningsvariasjon starter målevinduet på nytt. Det er ingen egen
ventetid. **Arm switch** sperrer ikke denne batterikontrollen; den styrer
fortsatt flyloggingen.

Kontrollen sammenligner tellerens gjenværende prosent med en grov
spenningsreferanse for valgt batteritype. Mulig overestimering kontrolleres mot
vinduets **laveste spenning**, og underestimering mot **høyeste spenning**.
Det største avviket bestemmer resultatet, målt i **prosentpoeng**.
Dialogen avrunder avviket opp til nærmeste 0,1 prosentpoeng; trekker du de to
avrundede prosentene fra hverandre, kan resultatet derfor bli 0,1 poeng lavere.

| Avvik | Resultat |
|---|---|
| 10 prosentpoeng eller mindre | Godtas automatisk; beregnet prosent og batterisegmentene vises. |
| Over 10, til og med 20 prosentpoeng | **CHECK PACK/COUNTER** vises i oransje på Deck og rødt på Digital. Gjenværende lading er ukjent. Kontroller batteri og sensor, og bruk **Accept battery...** for å lese begge prosentene og avviket før bekreftelse. |
| Over 20 prosentpoeng | Gjenværende lading forblir ukjent. Rett lading, batteriinnstillinger eller forbruksavlesning; menyen kan ikke omgå denne grensen. |

**Accept battery...** viser hva som hindrer kontrollen, blant annet
manglende eller uegnede kilder, målt strøm mot grensen, spenningsvariasjon eller
fremdrift i 10-sekundersvinduet. Et høyere tellerestimat varsler om mulig
overestimering; et lavere ber deg kontrollere forbruk, kapasitet og kalibrering
av sensoren. Bekreftelsen bruker det kontrollerte spenningsområdet, slik at
variasjon innenfor området ikke krever en identisk øyeblikksavlesning.
Aktuell telemetri og batterioppsettet må fortsatt være gyldige når du bekrefter.

For **LiFe** gir spenning ingen pålitelig prosentvis sammenligning.
Etter samme lavstrømskontroll må du kontrollere faktisk lading, kapasitet og
forbrukt mAh og bekrefte med **Accept battery...**. Denne batteritypen
har ingen beregnet spenningsprosent eller avviksverdi å godkjenne.

Godkjenningen gjelder denne batteritilkoblingen. Under flyging bruker VoltDeck
telleren uten å gjenta spenningssammenligningen, slik at spenningsfall under
belastning ikke trekker godkjenningen tilbake. Et tellerreset krever fremdeles
eksplisitt godkjenning. Sammenhengende bortfall av **Pack voltage** i **Pack loss
delay**, også ved bortfall av all modelltelemetri, krever ny kontroll. Omstart
av radioen eller endring av batterikilder, kapasitet, celletall eller type gir
også ny kontroll. Retur etter et langt opphold i widgetens batteriavlesninger
kan også kreve ny kontroll. Kortere gap beholder godkjenningen, men manglende
aktuell spenning eller forbruk viser fortsatt ukjent lading.

Dette er en plausibilitetskontroll ved stabil, lav belastning, ikke en måling
av lading etter full hvile. De separate referansene bruker [STs OCV-tabeller
for 4,20 V og 4,35 V](https://github.com/st-sw/STC3115GenericDriver/blob/master/Docs/Config/STC3115%20OCV%20curve%20-%20default%20register%20values.pdf)
for henholdsvis LiPo/Li-ion og LiHV. Temperatur, alder, selve batteriet og
gjenværende belastning påvirker resultatet. Visningen **Voltage estimate**
beholder sin eksisterende skala, også **3,57 V = 30%** for LiPo; den er ikke
referansen for denne kontrollen.

**CHECK CELLS/TYPE** betyr at høyeste spenning i kontrollen overstiger full
cellevolt for valgt batteritype med mer enn 0,15 V/celle. Rett
**Cells**, **Chemistry** eller spenningskilden; varselet kan ikke godtas bort
med tellermenyen. Totalspenningen kan ikke fastslå riktig celletall.

Kontroller batteriet og sensoren før du godtar en teller. **Ikke godta 0 mAh på
et delvis brukt batteri**: gjenopprett korrekt akkumulert forbruk, sett inn et
oppladet batteri eller velg **Voltage estimate** med begrensningene det har.
Kontrollen kan ikke gjenfinne manglende forbruk eller verifisere en feil strømkilde.
**Kontroller at batteriet er fulladet før hver flyging.** Sammenlign rapportert
forbruk i mAh med det laderen fyller tilbake over flere turer, til samme
ladenivå hver gang. Undersøk systematiske forskjeller og følg ESC-produsentens
kalibreringsanvisning dersom dette støttes; for eksempel har
[Scorpion Tribunus II Current Sensitivity Gain](https://www.scorpionsystem.com/files/download/Tribunus%20II%20Instructions%20-%20220922.pdf).
En bestått kontroll garanterer ikke en bestemt reserve ved landing.

<table>
<tr>
<td><img src="images/battery-checking.png" alt="Batterikontroll pågår"><br><b>Checking pack</b><br>Gjenværende lading er ukjent under kontrollen ved stabil, lav strøm.</td>
<td><img src="images/battery-manual-confirm.png" alt="Bekreftelse med 14 prosentpoeng avvik"><br><b>Manuell bekreftelse</b><br>Telleren viser 64 % og spenningsanslaget er 50 %. Kontroller batteriet før du godtar avviket på 14 prosentpoeng.</td>
</tr>
<tr>
<td><img src="images/battery-counter-check.png" alt="Varsel om forbrukstelleren"><br><b>Check pack/counter</b><br>Gjenværende lading er ukjent for dette 6S LiPo-batteriet ved 22,9 V, 303 mAh og 0 A.</td>
<td><img src="images/battery-blocked-dialog.png" alt="Avvik over 20 prosentpoeng med bare Close-knapp"><br><b>Over 20 prosentpoeng</b><br>Avviket er 38,4 prosentpoeng. Du kan bare velge Close.</td>
</tr>
<tr>
<td colspan="2"><img src="images/battery-cells-check.png" width="400" alt="Varsel om celletall eller batteritype"><br><b>Check cells/type</b><br>Med 5S valgt tilsvarer 25,2 V hele 5,04 V per celle. Kontroller celletall og batteritype.</td>
</tr>
</table>

## 3. Alerts

Alle varsler er på i et nytt oppsett. En oppgradering lar et varsel du har slått av, være av. **Alert on estimate** slås på én gang i eldre oppsett.

<table>
<tr><td><img src="images/voltdeck-setup-alert.png" alt="Varsel om lavt batteri, batterireserve og varsel om lav mottakerspenning"><br><b>Alerts</b></td><td><img src="images/voltdeck-setup-alert-more.png" alt="Tid mellom varsler, lydmappe og batterilyd"><br><b>Lydvalg under Advanced settings</b></td></tr>
</table>

| Felt | Hva det gjør |
|---|---|
| Low battery alert | Lyd ved **Battery reserve** eller lavere. Slår du det av, forsvinner bare lyden. Farger og **LOW BATTERY** vises fortsatt. |
| Alert on estimate | Bruk også lyden når ladenivået kommer fra Smart Fuel eller Voltage estimate. Et spenningsestimat må være lavt i fem sekunder først. Smart Fuel har egne startpip. |
| Battery reserve | 1–90 %, normalt 30 %. Styrer også [batterifargene](#batterifarger): rødt ved reserven, oransje opptil 5 og gult opptil 10 prosentpoeng over. |
| Low RX voltage alert | To korte pip og **LOW RX VOLTAGE** etter to sekunder ved grensen eller lavere. Varselet følger **RX1 voltage** og **RX2 voltage**. Slår du det av, forsvinner både lyd og tekst. |
| RX voltage limit | 3,0–10,0 V, normalt 4,5 V for 5 V-forsyning. Tilpass den til mottakerstrømmen. |
| Repeat interval (Advanced settings) | Korteste tid mellom varsler, i sekunder. |
| Audio folder (Advanced settings) | Mappe for lydvelgeren, normalt `/audio`. Endre mappen og åpne konfigurasjonen på nytt før du velger fil. |
| Battery WAV (Advanced settings) | Egen lyd for batterivarselet. Velg PCM WAV: **32 kHz, mono, 16-bit**. Manglende eller ugyldig fil gir en tone. |

### Velg RX voltage limit

| Mottakerstrøm | Utgangspunkt |
| --- | --- |
| 5 V BEC eller 4-cellers NiMH | 4,5 V |
| 5-cellers NiMH | 5,6 V |
| 2S LiFe, Li-ion eller LiPo rett inn | Følg nedre grense fra batteriprodusenten. Den ligger godt over 4,5 V. |
| 1S-forsyning | Omtrent 3,5 V |

En levende måling på 0 V regnes som lav. En mistet sensor viser streker og gir ikke dette varselet. Er en koblet forsyning ikke montert, tømmer du feltet i **Sensor setup**.

![Mottakerspenning på 4,4 V med LOW RX VOLTAGE](images/low-rx-voltage.png)

Neste varsel venter til valgt lyd er ferdig. Kort tilbakekomst eller manglende
avlesninger starter ikke venteintervallet på nytt. Preview spiller ikke varsler.
Disse valgene endrer ikke ETHOS sine egne telemetrialarmer.

## 4. RF limits

**RF1** og **RF2** velges i [Sensor setup](#sensor-setup). Alle feltene i denne delen ligger under **Advanced settings**. Når bryteren er av, beholder RF-profiler, skala og grenser de lagrede verdiene.

![RF-profiler](images/voltdeck-setup-rf.png)

![Resterende RF-grenser](images/voltdeck-setup-rf-more.png)

| Felt, i menyrekkefølge | Funksjon |
|---|---|
| RF1 profile (Advanced settings) | **ACCESS / TD / TW**, **ACCST** eller **Custom**, for første RF-plass og dens flygraf. Velg protokollen, ikke bare etter frekvensen i sensornavnet. |
| RF2 profile (Advanced settings) | Samme valg for andre RF-plass og dens flygraf. |
| RSSI scale min (Advanced settings) | Nedre ende av RSSI-måler/-graf, i dB. |
| RSSI scale max (Advanced settings) | Øvre ende av RSSI-måler/-graf, i dB; må overstige minimum. VFR bruker alltid 0–100%. |
| RF1 low RSSI (Advanced settings) | Gul RSSI-grense i dB for plass 1; aktivt med **RF1 profile = Custom**. |
| RF1 critical RSSI (Advanced settings) | Rød RSSI-grense i dB for plass 1; aktivt med **Custom**. |
| RF1 early VFR (Advanced settings) | Gul VFR-grense i % for plass 1; aktivt med **Custom**. |
| RF1 low VFR (Advanced settings) | Rød VFR-grense i % for plass 1; aktivt med **Custom**. |
| RF2 low RSSI (Advanced settings) | Gul RSSI-grense i dB for plass 2; aktivt med **RF2 profile = Custom**. |
| RF2 critical RSSI (Advanced settings) | Rød RSSI-grense i dB for plass 2; aktivt med **Custom**. |
| RF2 early VFR (Advanced settings) | Gul VFR-grense i % for plass 2; aktivt med **Custom**. |
| RF2 low VFR (Advanced settings) | Rød VFR-grense i % for plass 2; aktivt med **Custom**. |

Velg **Custom** før du endrer grensene for den plassen. Både dB- og %-grensene
er tilgjengelige fordi hovedskjerm og graf kan bruke ulike typer RF-kilde.

| Profil | RSSI gul / rød | VFR gul / rød |
|---|---|---|
| ACCESS / TD / TW | ≤35 / ≤32 dB | ≤95 / ≤50% |
| ACCST | ≤45 / ≤42 dB | ≤95 / ≤50% |
| Custom | Dine grenser for plassen | Dine grenser for plassen |

Dette er visuelle grenser. De setter ikke radioens alarmer;
95% er VoltDecks tidlige VFR-markering, ikke en ETHOS-alarmgrense.

## 5. Lower deck

![Nedre visning](images/voltdeck-setup-lower-deck.png)

![Resterende innstillinger for nedre visning](images/voltdeck-setup-lower-deck-more.png)

| Felt | Funksjon |
|---|---|
| Show | **Only Custom**, **RPM**, **Watts**, **Cell volts**, **Voltage estimate**, **RPM + Watts**, **RPM + W + cell** eller **Hidden**. En valgt **Custom value** vises sammen med de andre verdiene. |
| Meter style | **Numeric** viser tallene. **Retro LCD** legger til liggende søyler på Deck og segmenterte målere på Digital. Valget er inaktivt når **Show** står på **Hidden**. |
| Custom position | Aktivt når **Custom value** er valgt i [Sensor setup](#sensor-setup). Velg **1**, **2** eller **3** regnet fra venstre på Deck og ovenfra på Digital. Velger du en plass etter siste felt, vises Custom sist. |
| Custom label | Aktivt når Custom er med i visningen. Tomt felt bruker kildenavnet. |
| Custom min (Advanced settings) | Målerens nedre grense; aktivt når Custom er med i **Retro LCD**. |
| Custom max (Advanced settings) | Målerens øvre grense; aktivt når Custom er med i **Retro LCD**. Må overstige minimum. |
| Decimals (-1 auto) (Advanced settings) | Aktivt når Custom er med. **-1** følger kildens desimaler; 0–3 velger fast antall. |
| Red zone (Advanced settings) | Angir hvor mange prosent av skalaen som må nås før **Retro LCD** på Digital viser røde segmenter for RPM, Watts og Custom. Cell volts og Voltage estimate bruker batterigrensene. |
| Watt max (Advanced settings) | Øvre grense i W, aktivt når **Watts** inngår i en **Retro LCD**-visning. |

Watt beregnes fra **Pack voltage × Current**, uten behov for en egen effektsensor.
Det er elektrisk tilført effekt. Cellevolt er **Pack voltage ÷ Cells**;
gjennomsnittet kan ikke avsløre en svak enkeltcelle. Spenningsestimatet nederst
kan vises samtidig som hovedbatteriets prosent beregnes fra forbruk.

### Eksempel: turtall, effekt og ESC-temperatur

Sett **Show = RPM + Watts** og velg temperatursensoren i ESC-en som **Custom value** i Sensor setup. Eksemplet bruker **Custom position = 3** og skalaen 0–150 °C. Grensene styrer bare målerskalaen. Velg **Only Custom** for å vise denne kilden alene.

| Custom position | Første felt | Andre felt | Tredje felt |
|---|---|---|---|
| 1 | Custom | RPM | Watts |
| 2 | RPM | Custom | Watts |
| 3 | RPM | Watts | Custom |

Med **Deck + Image source = Hidden** fordeles de valgte verdiene over den nedre instrumentstripen. **RPM + W + cell** sammen med Custom viser alle fire verdier. **Custom position** 1–3 beholdes som plassering, og Custom får ikke en ny MAX-verdi.

Deck med bilde og Digital har plass til tre felt. Med **RPM + W + cell** erstatter Custom cellefeltet. Fjern Custom for å få det tilbake. **Lower deck → Show → Hidden** skjuler hele instrumentstripen. Ved telemetribortfall viser feltet streker til målingene er tilbake.

![RPM, Watts og Custom-temperatur](images/native-voltdeck-custom-position-3.png)

### Cellevolt: skala og farger

**Cell volts** har en fast skala for valgt batteritype. Tallet og måleren følger gjennomsnittlig cellespenning. De blir røde ved og under nedre grense og over øvre grense.

| Chemistry | Målerskala, V/celle | Nedre rødgrense, V/celle | Øvre grense, V/celle |
|---|---|---|---|
| LiPo | 3,27–4,20 | 3,57 | 4,20 |
| LiHV | 3,37–4,35 | 3,685 | 4,35 |
| Li-ion | 2,97–4,20 | 3,36 | 4,20 |
| LiFe | 2,77–3,65 | 3,055 | 3,65 |

For LiPo er celleverdien oransje over 3,57 til og med 3,615 V, gul over 3,615
til og med 3,66 V, og grønn over 3,66 til og med 4,20 V. Andre typer bruker de
samme 30/35/40%-grensene i sitt eksisterende lineære spenningsestimat.
Disse grensene følger ikke **Battery reserve**.
Hovedbatteriets prosent følger valgt beregningsmetode og avrundes til heltall;
fargen kan derfor avvike fra celleverdien nær en grense.
Cellefargen følger uavrundet spenning: en vist verdi på 4,20 V kan ligge litt
over 4,20 V og derfor være rød.

Dette er omtrentlige visningsgrenser, ikke en måling av faktisk lading.
LiPo-estimatet beholder **3,57 V = 30%**; belastning og spenningsrestitusjon
påvirker målingen. LiHV har **4,35 V** som øvre grense, i samsvar med
[Tattus LiHV-veiledning](https://www.genstattu.com/content/instock/LiHv-Manual.pdf).
Følg alltid batteriprodusentens merkede grenser, også for LiFe.
Gjennomsnittet som vises kan ikke fastslå om hver enkeltcelle er innenfor
sine grenser.

![LiPo-cellevolt ved nedre rødgrense](images/cell-voltage-lipo-low.png)

![LiHV-cellevolt ved fulladet grense](images/cell-voltage-lihv-full.png)

## 6. Motor / RPM

RPM-sensoren velges i [Sensor setup](#sensor-setup).

![Motor- og RPM-innstillinger](images/voltdeck-setup-rpm.png)

| Felt | Funksjon |
|---|---|
| RPM value | **Measured RPM** eller **KV x volts (est.)**. Aktivt når nedre visning inkluderer RPM. |
| Motor KV | Motorens KV i rpm/V. Brukes av KV-estimat, **Full-pack KV**-skala og flyloggens KV-potensial. Logging holder feltet aktivt også uten RPM nederst. |
| Estimate factor (Advanced settings) | 10–100%, aktivt ved KV-estimert RPM-visning. Standard 100% viser friløpspotensial; velg en lavere faktor bare ut fra målinger av eget motor-/propelloppsett. |
| RPM scale (Advanced settings) | **Manual** eller **Full-pack KV**, aktivt for en RPM-måler med **Retro LCD**. Sistnevnte gir fast fulladet skala ut fra batteritype, celletall og KV. |
| RPM max (Advanced settings) | Manuell skalagrense i rpm. Tilgjengelig som reservegrense dersom **Full-pack KV** mangler gyldig KV-verdi. Aktivt bare for den aktuelle RPM-skalaen i **Retro LCD**. |

KV × aktuell pakkespenning beregner et elektrisk turtallspotensial.
Det måler ikke akselturtallet. Visningen er merket **RPM ESTIMATE**.
Faktoren gjelder estimert visning; flyloggens **KV potential** er uten denne
korreksjonen.

## 7. Flight log

![Flylogginnstillinger](images/voltdeck-setup-flight.png)

![Flytelling og tidsgrenser for økten](images/voltdeck-setup-flight-more.png)

![Automatisk loggvisning, nullstilling av flyteller og Preview](images/voltdeck-setup-flight-end.png)

| Felt, i menyrekkefølge | Funksjon |
|---|---|
| Enable log | Slår på kvalifisering og modellspesifikk flytelling. |
| Arm switch | Faktisk armeringsbryter eller logisk betingelse. Kreves ved logging. Må være av for manuell godkjenning med Smart Fuel, Percent sensor eller Voltage estimate. Valgt bryter må også være av ved oppstartskontroll med Smart Fuel. Consumed mAh kan kontrolleres uten ARM. |
| Throttle source | Faktisk gasskontroll/-kanal. Aktivt for diagnostikk også med logging av. |
| Airborne gate | Valgfri. PÅ tillater opptjening av flytid. La feltet stå på **---** hvis du ikke bruker det. **Always on** tillater logging, men sperrer startkontrollen i Smart Fuel fordi en valgt bryter må stå AV under kontrollen. |
| Throttle low (raw) (Advanced settings) | Råverdi ved null gass, vist i **Flight diagnostics**. Standard -1024. |
| Throttle high (raw) (Advanced settings) | Råverdi ved full gass. Standard 1024; må overstige nedre endepunkt. Begge endepunktene er aktive for diagnostikk. |
| Flight minimum (Advanced settings) | Minst opptjent kvalifiseringstid; standard 60 s. Aktivt med logging på. |
| Throttle gate (Advanced settings) | Normalisert gassgrense; standard 50%. Aktivt med logging på. |
| High throttle time (Advanced settings) | Opptjent tid ved/over gassgrensen; standard 5 s. Aktivt med logging på. |
| Pack loss delay (Advanced settings) | Sammenhengende bortfall av gyldig, positiv **Pack voltage** før økten avsluttes; standard 10 s, område 3–120 s. Alltid aktivt fordi det også krever ny batterikontroll og tillater ny forbruksavlesning etter batteribortfall. |
| Auto-open log | Åpner loggen etter en kvalifisert økt. Aktivt med logging på; standard Av. |
| Extra log delay (Advanced settings) | Ekstra ventetid etter **Pack loss delay**; standard 5 s, område 0–120 s. Aktivt når logging og automatisk åpning er på. |
| Reset flight count | Aktivt med logging på. **Reset...** åpner bekreftelse. Dearm og koble fra batteriet lenge nok til at økten avsluttes først. Bekreftelse nullstiller modellens teller og fjerner beholdt logg. |

Grafene bruker **RF1** og **RF2** hvis du ikke velger **Log RF1** eller **Log RF2** i [Sensor setup](#sensor-setup).

Les gassendepunktene i **Flight diagnostics**, ikke bare prosentene i
kanalmonitoren. Kilder kan bruke -1024/+1024, -100/+100 eller 0/100.
VoltDeck omregner valgt område til 0–100%; midtstilling kan derfor være 50%
selv om kanalmonitoren viser 0%.

Kvalifisering krever ARM PÅ, gyldig gass og pakkespenning, godkjent airborne gate
og begge tidskravene. Sekundene over gassgrensen summeres.
En armert benktest kan kvalifisere; en airborne-betingelse kan filtrere bedre,
men beviser ikke at modellen flyr. Slå av logging ved benkarbeid som ikke skal
telles.

**PACK LOW @** viser flytid og strøm da den laveste pakkespenningen ble registrert. Manglet strømavlesningen, ser du streker.

### En økt per batteritilkobling

Dearming eller airborne gate AV pauser opptjent tid. Rearming med samme
tilkoblede batteri fortsetter samme logg; økten kan telles bare én gang.
RF-historikken fortsetter gjennom pausene, mens opptjent flytid stopper.

Bare sammenhengende pakkebortfall i **Pack loss delay** avslutter økten.
Spenning tilbake før fristen lar økten fortsette. Positivt spenningsfall avslutter
ikke økten. Langt telemetribortfall kan ligne frakobling, mens et batteribytte
raskere enn forsinkelsen kan bli oversett.

Siste kvalifiserte logg beholdes etter at modellen slås av og mens neste flyging
kvalifiseres. En avvist kandidat erstatter den ikke. Flytelleren lagres per modell;
siste statistikk og grafer forsvinner ved omstart av radioen eller modellbytte.

### Automatisk åpning av flylogg

Med **Pack loss delay = 10 s** og **Extra log delay = 5 s** åpnes loggen omtrent
15 s etter sammenhengende pakkebortfall. Bare en ny, avsluttet og kvalifisert økt
utløser byttet. Spenning tilbake, modellbytte, logging/auto-open av, preview,
konfigurasjon eller manuelt visningsbytte avbryter ventende åpning.
Den skjer én gang for flygingen, inne i VoltDecks gjeldende widgetfelt.

### Flight diagnostics

Åpne **Flight log** fra Home, og velg **Diagnostics** nederst til høyre.
Knappen er tilgjengelig også før en flyging er registrert. Med scrollehjulet
ruller du til høyre for å velge knappen og korttrykker for å åpne; rull til venstre
for å fjerne markeringen. Berøring åpner knappen direkte. **RTN** går til Dashboard.

Diagnostikken viser rå/beregnet gass, endepunkter, ARM, airborne gate,
pakkespenning og fremdrift mot begge tidskravene. Les statuslinjen sammen med
de enkelte vilkårene. **LOG DISABLED** betyr at logging er av selv om øvrige
vilkår passerer. Diagnostikken endrer ikke radioens sikkerhetsfunksjoner.
Hold motoren sikkert deaktivert mens du kontrollerer gassendepunkter.

![Diagnostics-knapp i en tom flylogg](images/flight-log-empty.png)

![Flydiagnostikk uten valgt airborne-kilde](images/flight-diagnostics.png)

Her er gassen på 75 %. Kravet om fem sekunder over gassgrensen er oppfylt, men bare 12 av 60 sekunder er registrert. I neste eksempel har det gått 65 sekunder med gassen på null. Begge tidskrav må være oppfylt før telleren øker.

![Flydiagnostikk med Always on som ARM-kilde og null gass](images/flight-diagnostics-always-on.png)

## 8. Preview

**Synthetic preview** gir eksempelverdier for å se på utformingen. Det teller ikke flyginger,
spiller ikke varsler og endrer ikke reelle forbrukssperrer eller maksimumsverdier.
Slå det av før kontroll av modelltelemetri eller godkjenning av forbruksteller.

Preview beholder et godkjent batteri når reell telemetri fortsetter. Et faktisk
bortfall av batterispenning i **Pack loss delay** under Preview krever ny kontroll
når du går tilbake til aktuelle avlesninger.

## Widgetmenyen

Home-menyen ved korttrykk har fem valg som vises uten scrolling.
Når en av Home-menyene er åpen, står bakgrunnen stille i opptil **30 sekunder**.
Den oppdateres igjen når menyen lukkes eller tiden er ute. Telemetri, varsler og
flylogging fortsetter hele tiden.

| Menyvalg | Resultat |
|---|---|
| Flight log / Dashboard | Bytter mellom hovedvisning og flylogg. |
| Reset live peaks | Nullstiller hovedskjermens RPM- og Watt-maksimum. Endrer ikke flyteller eller maksimum i registrert flylogg. |
| Accept battery... | Viser batteristatus. Lar deg godkjenne gul [Smart Fuel](#smart-fuel)-start, vurdere SMART REVIEW eller kontrollere en teller. Ved SMART BLOCKED vises råd om ny tilkobling. [Consumed mAh](#kontroll-før-gjenværende-lading-vises) har egen avviksgrense. Godkjenning endrer verken sensoren eller flytelleren. |
| Configure widget | Åpner gruppene ovenfor. |
| Configure screens | Åpner ETHOS' skjermkonfigurasjon. |

**Diagnostics** ligger inne i Flight log. Når Flight log eller Diagnostics er valgt,
går **RTN** til Dashboard. Er en meny eller dialog åpen, lukker første RTN den.
Et ekstra RTN på Dashboard følger ETHOS' vanlige navigasjon og kan fjerne widgetens
fokus. Langt trykk åpner fortsatt ETHOS-menyen Reset flight / Reset telemetry / Reset timers.

## Visningseksempler

### RPM, Watt og gjennomsnittlig cellevolt

<table>
<tr>
<td><img src="images/native-voltdeck-lower-2-retro.png" alt="LCD målt RPM"><br><b>RPM / Retro LCD</b><br>Measured RPM, Manual, RPM max 12000.</td>
<td><img src="images/native-voltdeck-lower-6-retro.png" alt="RPM og elektrisk effekt"><br><b>RPM + Watts / Retro LCD</b><br>Watt max 1500 W.</td>
</tr>
<tr>
<td><img src="images/native-voltdeck-lower-7-retro.png" alt="RPM Watt og gjennomsnittlig cellevolt"><br><b>RPM + W + cell / Retro LCD</b></td>
<td><img src="images/native-voltdeck-lower-2-numeric.png" alt="RPM som tall"><br><b>RPM / Numeric</b></td>
</tr>
<tr>
<td><img src="images/native-voltdeck-lower-3-retro.png" alt="Watt som LCD"><br><b>Watts / Retro LCD</b></td>
<td><img src="images/native-voltdeck-lower-4-numeric.png" alt="3,80 V i gjennomsnitt per celle"><br><b>Cell volts / Numeric</b><br>22,8 V fordelt på seks celler gir 3,80 V per celle.</td>
</tr>
</table>

Bildene viser 22,8 V × 24,5 A, omtrent **559 W** elektrisk tilført effekt.
22,8 V ÷ 6 celler gir **3,80 V** gjennomsnittlig cellevolt.
Manglende spenning/strøm vises med streker fremfor oppdiktet effekt.

### Valgfri telemetri og KV-estimat

![Valgfri temperaturmåler](images/native-voltdeck-lower-1-retro.png)

Velg **Only Custom**, en temperaturkilde, etiketten **ESC TEMP**, område
0–150 °C og 0 desimaler. Den faktiske temperaturenheten kommer fra kilden.

![KV-basert RPM-estimat](images/native-voltdeck-kv-estimate.png)

Eksemplet bruker **RPM / Retro LCD**, **RPM value = KV x volts (est.)**, **Motor KV = 500**, **Estimate factor = 90%**, **RPM scale = Manual** og **RPM max = 12000**. Ved 22,8 V blir det 500 × 22,8 × 0,90 = **10260 rpm**. Faktoren er et illustrasjonsvalg, ikke en generell korreksjon for propellbelastning. Dette er estimert turtall, ikke en måling.

### Batterifarger

Tabellen viser ordinære farger når **Battery reserve** står på 30 %. En høyere eller lavere reserve flytter alle grensene like mye. [Smart Fuel](#smart-fuel) har egne startfarger. Den røde reservegrensen gjelder fortsatt.

| Gjenværende lading | Farge |
|---|---|
| Over 40% | Grønn |
| Over 35%, til og med 40% | Gul |
| Over 30%, til og med 35% | Oransje |
| 30% eller lavere | Rød |

<table>
<tr>
<td><img src="images/battery-yellow-40.png" alt="Batteri 40 prosent"><br><b>40%: gul</b></td>
<td><img src="images/battery-orange-35.png" alt="Batteri 35 prosent"><br><b>35%: oransje</b></td>
</tr>
</table>

![Batteri 30 prosent med lavbatterimarkering](images/battery-red-30.png)

### VFR-grafer i stedet for RSSI

![Flylogg med VFR-grafer](images/flight-log-vfr.png)

**RF1/RF2** på hovedskjermen kan vise RSSI i dB, mens **Log RF1/RF2**
viser VFR i %. Dette er ulike målinger. Velg grafkilder før flyging;
hver økt beholder kildene, navnene og enhetene fra starten.
Visuelle profiler kan fortsatt justeres. Manglende data gir brudd i kurven;
korte fall beholdes. Sanntidsgrafen kan ligge noen sekunder etter.

![Inaktive RF-kilder beholder navn og enhet](images/rf-inactive-units.png)

![Flylogg med RSSI-grafer](images/flight-log-rssi.png)

RSSI-eksemplet bruker **ACCST** med 45/42 dB som visuelle grenser.
Oppsummeringen skiller målt RPM fra KV-potensial og viser flytid,
maksimal strøm/Watt, pakkespenning lav/høy og modellens flyteller.

### Bilder av batteriøktene

| Motor dearmert, samme batteri | Batteriet frakoblet lenge nok |
|---|---|
| ![Kvalifisert økt pauset](images/flight-paused.png) | ![Siste kvalifiserte logg beholdes](images/flight-last-retained.png) |
| Teller 3 og samme logg beholdes. | LAST FLIGHT LOG beholdes med teller 3. |

| Neste flyging kvalifiseres | Neste flyging har kvalifisert |
|---|---|
| ![Forrige logg mens neste kvalifiseres](images/flight-next-qualifying.png) | ![Ny kvalifisert flyging](images/flight-next-qualified.png) |
| Forrige logg beholdes; telleren er fortsatt 3. | Telleren blir 4; ny logg erstatter den gamle. |

Kontroller kilder, kapasitet, celletall, forbruksreset, varselgrenser, lyd og
kontrollvilkår for modellen før flyging. Ta sikkerhetskopi av modell og SD-kortinnstillinger,
og behold radioens egne alarmer og failsafe.
