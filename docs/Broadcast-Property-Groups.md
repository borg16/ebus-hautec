# Gemeinsame Eigenschaften in Broadcast-Nachrichten

Felder mit derselben oder wahrscheinlich derselben fachlichen Bedeutung tragen
über die Broadcast-Modelle hinweg denselben englischen Namen. Damit lassen sie
sich in Home Assistant, Grafana und anderen Auswertungen leichter gruppieren.
Der Heizkreis bleibt durch den Nachrichtennamen erkennbar; `operatingState` in
`TimeAndStatus_1102` und `TimeAndStatus_1103` sind also getrennte HK1-/HK2-Werte.

## Gut belegte Gleichbenennungen

| Gemeinsamer Feldname | Nachrichten und Felder | Einordnung |
| --- | --- | --- |
| `outsideTemperature` | `DateTimeBroadcast.outsideTemperature`, `OperatingStatus_1100.outsideTemperature`, `OperatingStatus_1101.outsideTemperature` | Außentemperatur in drei Nachrichten. |
| `dhwLoadingStatus` | `OperatingStatus_1100.dhwLoadingStatus`, `OperatingStatus_1101.dhwLoadingStatus` | Beide Bits werden als Warmwasser-Lade-/Nachlaufstatus interpretiert. Gestützt durch die [Leistungsmessung vom 15.–18.12.2026](Pumpen-Leistungsmessung-2026-12-18.md): Das `1100`-Bit wird 17–26 s nach dem Anlauf von M5 + M4.2 gesetzt und fällt 3–73 s nach deren Nachlaufende, nie vorher; `1101` meist ~10 s später. Kein Nachweis für den Verdichterlauf. |
| `fa2StageActive` | `OperatingStatus_1100.fa2StageActive`, `OperatingStatus_1101.fa2StageActive` | Beide mit der FA2-Stufe verglichen; Übergangssamples können abweichen, physischer Ausgang nicht bestätigt. Die Einschaltzeit entspricht den Betriebsstunden **WE 1** des Reglers, ist aber nicht der Lauf von K2 ([Auswertung 20.12.2026](Betriebsstunden-WE0-WE1-2026-12-20.md)). |
| `systemStage1Enable` | `OperatingStatus_1100.systemStage1Enable`, `OperationalData.systemStage1Enable` | In der ersten Nachricht ausdrücklich als identischer logischer Statuskandidat bezeichnet. Kein gemessener Verdichterzustand. |
| `heatPumpFlowTemperature` | `TemperatureValues_1000.heatPumpFlowTemperature`, `TemperatureValues_1001.heatPumpFlowTemperature` | Wahrscheinliche gemeinsame TWV-Zuordnung. `10 00` ist per direktem `00-07`-Vergleich gestützt; für `10 01` fehlt der direkte Vergleich. |
| `heatPumpReturnTemperature` | `TemperatureValues_1000.heatPumpReturnTemperature`, `OperationalData.heatPumpReturnTemperature` | Beide als Wärmepumpen-Rücklauf benannt. Der zeitgleiche Vergleich der beiden Broadcastwerte ist nicht dokumentiert. |
| `domesticHotWaterTemperature` | `OperationalData.domesticHotWaterTemperature`, `TemperatureValues_1000.domesticHotWaterTemperature`, `TemperatureValues_1001.domesticHotWaterTemperature` | Vereinheitlichte Benennung der `tb`-Werte. Die Identität und genaue Messstelle sind nicht durch einen direkten Vergleich bestätigt. |
| `hotWaterTargetTemperature` | `ControlCommands.hotWaterTargetTemperature`, `TemperatureTargets_1003.hotWaterTargetTemperature` | Beide als Warmwasser-Sollwert bezeichnet. Direkter Telegrammvergleich/Firmwarebestätigung fehlt. |
| `minutes` | `TimeAndStatus_1102.minutes`, `TimeAndStatus_1103.minutes` | Gemeinsamer Minutenwertname für HK1 bzw. HK2; die Werte bleiben getrennte Entitäten. |
| `operatingState` | `TimeAndStatus_1102.operatingState`, `TimeAndStatus_1103.operatingState` | Gleiche dokumentierte Codierung: `01` Heizen/Tag, `00` Absenken/Nacht, `04` Aus. HK1 und HK2 getrennt halten. |
| `operatingMode` | `TimeAndStatus_1102.operatingMode`, `TimeAndStatus_1103.operatingMode` | Gleiche dokumentierte Codierung `03` bis `50`; HK1 und HK2 getrennt halten. |
| `timeProgram` | `TimeAndStatus_1102.timeProgram`, `TimeAndStatus_1103.timeProgram` | Gleiche dokumentierte Codierung `01`, `03`, `05` für Programm 1, 2, 3. HK1 und HK2 getrennt halten. |

Die Temperaturgruppen mit nur plausibler Zuordnung wurden gleich benannt, damit
eine spätere Auswertung sie leicht nebeneinanderstellen kann. Bis ein direkter
Vergleich vorliegt, sollten sie als getrennte Quellen behandelt und nicht
ungeprüft zu einer einzigen Messreihe verschmolzen werden.

## Nutzung in Home Assistant

Die Nachricht bleibt Teil der Entitätskennung und unterscheidet gleichnamige
Felder, zum Beispiel HK1 von HK2. In einer gemeinsamen Karte oder Statistik
kann die Auswertung die Felder anhand des gemeinsamen Namens auswählen. Bei
versetzt ausgesendeten Statuswerten jeweils den letzten gültigen Wert nutzen;
Temperaturen nicht addieren oder mitteln.

Die Feldnamen stehen auch in der Migrationstabelle in
[Broadcast-Messages.md](Broadcast-Messages.md). Die eigentlichen Telegramm-
Offsets und Datentypen wurden nicht verändert.
