# Broadcast-Umbenennung und Migration

Die TEM-Broadcastdefinitionen verwenden jetzt sprechende englische Namen. Die
Umbenennung ist in `broadcast.tsp` umgesetzt und mit `npm run build:csv`
erfolgreich in die ebusd-CSV-Ausgabe übernommen worden.

## Nachrichten

| Bisheriger Modellname | Neuer Modellname | Selektor |
| --- | --- | --- |
| `Status0a` | `OperatingStatus_1100` | `11 00` |
| `Status0b` | `TemperatureValues_1000` | `10 00` |
| `Status1a` | `OperatingStatus_1101` | `11 01` |
| `Status1b` | `TemperatureValues_1001` | `10 01` |
| `Status2a` | `TimeAndStatus_1102` | `11 02` |
| `Status2b` | `ControllerData_1002` | `10 02` |
| `Status3a` | `TimeAndStatus_1103` | `11 03` |
| `Status3b` | `TemperatureTargets_1003` | `10 03` |

Die neuen Modellnamen ändern die ebusd-Nachrichtennamen und damit bestehende
MQTT-Topics. Beispielsweise muss ein Verbraucher für `Status0a` auf
`OperatingStatus_1100` umgestellt werden. Archivierte Mitschnitte bleiben
unverändert und behalten die Namen, die beim Aufzeichnen aktiv waren.

## Felder

Die Felder wurden dort vereinheitlicht, wo mehrere Nachrichten dieselbe oder
wahrscheinlich dieselbe Eigenschaft übertragen. Die vollständige Alt-/Neu-
Tabelle steht in [Broadcast-Messages.md](Broadcast-Messages.md#field-rename-map).
Beispiele für gemeinsame Namen sind `outsideTemperature`, `dhwLoadingStatus`,
`fa2StageActive`, `heatPumpFlowTemperature`, `domesticHotWaterTemperature`,
`hotWaterTargetTemperature`, `minutes`, `operatingState`, `operatingMode` und
`timeProgram`. Die Zuordnung und ihre Sicherheit sind in
[Broadcast-Property-Groups.md](Broadcast-Property-Groups.md) dokumentiert.

Der CSV-Emitter schreibt Feldnamen kleingeschrieben, ohne CamelCase-Grenzen:
`heatPumpFlowTemperature` wird beispielsweise als `heatpumpflowtemperature`
ausgegeben. Dadurch ändern sich Feldnamen in MQTT-Nutzdaten und daraus
abgeleitete Metriknamen. Auch die Feldumbenennungen sind deshalb in bestehenden
Home-Assistant-, VictoriaMetrics- und Grafana-Konfigurationen nachzuführen.

## Unverändert

Die Selektoren, Bytepositionen, Feldtypen und Einheiten wurden nicht geändert.
Die fachliche Bedeutung bleibt an den in den Referenzen genannten Stellen
vorläufig, wo die Zuordnung ausdrücklich nur als Kandidat markiert ist.

Nach Änderungen an Typespec-Definitionen die CSV-Dateien neu erzeugen:

```sh
npm run build:csv
```
