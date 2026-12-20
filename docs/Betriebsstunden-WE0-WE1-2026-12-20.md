# Betriebsstunden und Anlaufzähler WE 0 / WE 1, Auswertung 20.12.2026

Quelle: mitgehörte Telegramme `Remote1/OperatingHoursUnit1` und
`Remote1/StartCounterUnit1` (ebusd → VictoriaMetrics, 06.10.–20.12.2026),
dazu die Bits `Burner1/…Feuerungsautomat1AnRegler.flame`,
`Burner2/…Feuerungsautomat2AnRegler.flame` und
`OperatingStatus_1100.fa2StageActive`. Zum Vergleich die aus der Leistungsmessung
(Shelly Pro 3EM, siehe [Pumpen-Leistungsmessung](Pumpen-Leistungsmessung-2026-12-18.md))
ermittelten Verdichterlaufzeiten in Home Assistant (ab 25.11.2026). Es wurden
keine Anlagenparameter verändert und keine Abfragen gesendet.

## Ergebnis

- **Beide Nachrichten wechseln alle 10 Minuten zwischen zwei Datensätzen**,
  unterschieden durch `heatingId` = 0 bzw. 1 (im Bedienteil als **WE 0** und
  **WE 1** bezeichnet). Der zweite Datensatz folgt etwa 15–20 s nach dem ersten.
  `Remote2/…Unit2` trägt dieselben Werte (etwa 40 s später).
- **WE 0 = Einschaltdauer und Einschaltflanken von `Burner1 flame`.**
  Über 74 Tage (07.10.–19.12.) zählt WE 0 **1385,2 h**, `Burner1 flame` war
  **1386,3 h** gesetzt; der Anlaufzähler WE 0 stieg um **185**, `Burner1 flame`
  hatte **183** steigende Flanken. Tageswerte stimmen bis auf ±0,1 h überein (Ausnahme 05.11., siehe unten)
  (Raster 10 min). `Burner1 flame` entspricht nach der Leistungsmessung dem Lauf
  des Abluftverdichters K1, also sind **WE 0 die Betriebsstunden und Starts von
  K1**. Gegenprobe Home Assistant (Laufzeit aus der Phasenleistung): 0,2–0,5 h/Tag
  mehr als WE 0, Starts pro Tag 05.–20.12. identisch.
- **WE 1 = Einschaltdauer und Einschaltflanken von `Burner2 flame` bzw.
  `fa2StageActive`** (beide Bits verlaufen gleich). Summe 07.10.–19.12.:
  WE 1 **215,8 h**, `Burner2 flame` **204,9 h**; Anlaufzähler WE 1 **33**,
  Flanken **31**. Die Differenz stammt vollständig aus dem 05.11.2026 (siehe
  unten). WE 1 zählt in Blöcken von Stunden, zum Beispiel 05.12. 20:11 bis
  07.12. 22:56 mit kurzen Unterbrechungen (~41 h, +6 Anläufe) oder 14.12.
  19:35–22:13 (2,6 h, +1).
- **WE 1 sind nicht die Betriebsstunden des Erdwärmeverdichters K2.** K2 läuft
  nach der Leistungsmessung in Takten von etwa 20 Minuten mit 12–23 Starts pro
  Tag, auch an Tagen, an denen WE 1 nicht weiterzählt (08.–13.12.: K2 5,9–9,0 h/Tag,
  WE 1 0 h). An Tagen mit WE 1 liegt die WE-1-Zeit deutlich über der K2-Laufzeit
  (25.–29.11.: WE 1 16,6–21,8 h/Tag, K2 8,4–11,0 h/Tag). WE 1 erfasst damit die
  Zeit, in der der Regler die zweite Stufe als „in Betrieb“ führt, nicht den
  physischen Verdichterlauf. Was der Regler in diesen Blöcken genau tut, ist offen.
- `stage2Enable` ist kein Ersatz: 14.10.–19.12. war es 1116,6 h gesetzt, WE 1
  zählte im selben Zeitraum ~192 h.

## Zählerstände

| Datum | WE 0 h | WE 0 Anläufe | WE 1 h | WE 1 Anläufe |
|---|---|---|---|---|
| 06.10.2026 | 218,2 | 89 | 41,5 | 18 |
| 20.12.2026 | 1626,4 | 277 | 257,35 | 51 |

Die Zähler sind über den ganzen Zeitraum monoton; es gab keinen Rücksprung.

## Ausfall 05.11.2026

Von 07:43 bis 23:34 fehlen in VictoriaMetrics alle ebus-Werte. Die Zähler holen
die Zeit danach in einem Schritt nach (WE 0 +2 Anläufe, WE 1 +10,93 h und +3
Anläufe um 23:42), die Bits dagegen nicht. Die Abweichungen in den Summen oben
entfallen vollständig auf diesen Tag.

## Lesefehler-Vermutung korrigiert

Bisher galt das kurze Springen von `StartCounterUnit*` alle 10 Minuten
(zum Beispiel auf 99) als Lesefehler. Es ist der Wert des jeweils anderen
Wärmeerzeugers: Am 11.10.2026 stand WE 0 bei 99 und WE 1 bei 18. Wer die Zähler
auswertet, muss nach `heatingId` trennen statt die Ausreißer zu filtern.

## Abbildung in Home Assistant

Trigger-Templates auf die MQTT-Topics `ebusd/Remote1/OperatingHoursUnit1` und
`ebusd/Remote1/StartCounterUnit1` übernehmen den Wert nur bei passender
`heatingid` und behalten sonst den alten Zustand:
`sensor.betriebsstunden_we_0`, `sensor.betriebsstunden_we_1` (h, Stunden +
Minuten/60), `sensor.anlaufzahler_we_0`, `sensor.anlaufzahler_we_1`, alle
`state_class: total_increasing`. Das Dashboard „Wärmepumpe“ stellt sie im
Abschnitt „Regler-Betriebsstunden (ebus WE 0 / WE 1)“ pro Tag, Woche und Monat
den Laufzeiten und Starts von K1 und K2 aus der Leistungsmessung gegenüber.

## Auswertung nachvollziehen

```sh
curl -s http://raspi:8428/api/v1/export \
  -d 'match[]={__name__=~"ebus_(hours|minutes|heatingid|startcounter)_value",topic=~"ebusd/Remote1/(OperatingHours|StartCounter)Unit1"}' \
  -d 'match[]={__name__=~"ebus_(fa2stageactive|flame|stage2enable)_value"}' \
  -d start=2026-10-01T00:00:00Z
```

Werte einer Nachricht haben denselben Zeitstempel; `hours`, `minutes` und
`heatingid` über den Zeitstempel zusammenführen, dann je `heatingid` die
Tagesdifferenz bilden und mit der Einschaltdauer bzw. den steigenden Flanken des
jeweiligen `flame`-Bits vergleichen.
