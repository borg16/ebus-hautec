# Pumpenschaltung aus der Leistungsmessung, 15.–18.12.2026

Quelle: Shelly Pro 3EM im Zuleitungskreis der Wärmepumpenanlage, Wirkleistung,
Spannung, Strom und Leistungsfaktor je Phase, aufgezeichnet von Home Assistant
mit etwa 1 s Auflösung. Dazu die ebusd-Broadcastwerte aus `OperatingStatus_1100`
und `OperatingStatus_1101` sowie Leistung und Sollwert der Jetline-Lüftersteuerung
(M17). Ausgewertet: 15.12.2026 00:00 bis 18.12.2026 ~21:20. Zeiten sind
Home-Assistant-Empfangszeiten (Europe/Berlin). Es wurden keine Anlagenparameter
verändert.

Pumpendaten laut Typenschild (Wilo RS25/6-3P, ungeregelt, drei Stufen) und
Einstellung laut Betreiber vom 18.12.2026:

| Stufe | Drehzahl | Strom | Leistung |
|---|---|---|---|
| III | 2200 min⁻¹ | 0,40 A | 93 W |
| II | 1900 min⁻¹ | 0,30 A | 67 W |
| I | 1450 min⁻¹ | 0,20 A | 46 W |

| Pumpe | Funktion | Stufe |
|---|---|---|
| M5 | Speicherladepumpe | I |
| M4.1 | Heizkreispumpe I (HWAL), Weg durch beide Wärmepumpen | III |
| M4.2 | Heizkreispumpe II (HCS), Weg nur durch die Erdwärmepumpe | III |
| M3 | Wärmequellenpumpe (Sole) | III |

## Ergebnis

- **Alle drei Heizungs-/Speicherpumpen liegen auf Phase A.** Ohne laufenden
  Verdichter zeigt Phase A nur drei Pegel:

  | Pegel A | Q | cos φ | Zustand |
  |---|---|---|---|
  | 10 W | 16 var | 0,54 | nur Steuerelektronik, keine Pumpe |
  | 85 W | 14,5 var | 0,99 | M4.1 (ohne Warmwasser) |
  | 122–124 W | 24 var | 0,98 | M5 + M4.2 (Warmwasser bzw. Nachlauf) |

- **M4.1 ≈ 75 W.** Gemessen allein, 81 % des Typenschildwerts der Stufe III.
- **Während der Warmwasserladung laufen M5 und M4.2 gemeinsam, ≈ 112–114 W.**
  M5 allein kann das auf Stufe I (46 W Typenschild) nicht erreichen. Mit dem
  Verhältnis 0,81 ergeben sich M5 ≈ 37 W und M4.2 ≈ 75 W, Summe 112 W.
  Das deckt sich mit der Betreiberbeobachtung vom 30.09.2026 im Kühlbetrieb
  ([Heating-Control-Analysis.md](Heating-Control-Analysis.md)).
- **Der Wechsel M4.1 → M5 + M4.2 ist ein einziger Sprung innerhalb ≤ 2 s**,
  ebenso der Rückwechsel. Beispiel 18.12. 05:37:23: A 86 → 138 W; 17.12.
  02:08:08: A 124 → 87 W. Das passt zur gemeinsamen Umschaltung über Ausgang 13
  (M5) und K11 (M4.1/M4.2). Der Rückwechsel entspricht −37 W / −8 var und ist
  damit genau M5 (8 Fälle, alle identisch).
- **M4.2 läuft während der gesamten Warmwasserladung, auch ohne Verdichter.**
  - An den K2-Flanken schaltet keine Pumpe mit: Phase A springt gegenüber B
    während Warmwasser um +33 / −37 W (≈ 40 Starts/Stopps), im Heizbetrieb um
    +38 / −42 W (≈ 25). Eine gekoppelte M4.2 ergäbe zusätzlich ~75 W.
  - 18.12. 05:37:23: M5 + M4.2 laufen an, die Abluft-WP folgt ~50 s später,
    die Erdwärmepumpe erst um 06:00.
  - Nach dem Ende der Abluft-WP laufen M5 und M4.2 rund 3 min nach
    (A = 124 W ohne Verdichter), z. B. 18.12. 18:57:24.
- **Die Pumpen tragen praktisch keine Blindleistung bei** (Kondensatormotoren).
  Die Blindleistung der Anlage stammt von den Verdichtern (~400–540 var je
  Phase), dem Lüfter M17 und der Elektronik.

## Abschaltung des Heizkreises seit 17.12.2026

Vom 14.11. bis 16.12.2026 lag Phase A an keinem Tag unter ~83 W: Eine
Heizkreispumpe lief ständig (Ausnahme 16.12. abends: Anlage zum Einbau der Lüftersteuerung stromlos, siehe unten). Seit
17.12.2026 22:39 schaltet die Regelung beide Heizkreispumpen zeitweise ab:

| Pumpen aus | Dauer | Anlass |
|---|---|---|
| 17.12. 22:39:35–23:46:32 | 67 min | Ende Warmwasser, M5 + M4.2 gleichzeitig aus |
| 18.12. 00:38:08–01:03:14 | 25 min | mit Ende der Abluft-WP |
| 18.12. 08:14:59–08:47:20 | 32 min | Ende Warmwasser, M5 + M4.2 gleichzeitig aus (−112 W) |
| 18.12. 08:56:53–09:08:14 | 11 min | mit Ende der Abluft-WP; dazwischen 09:01:44–09:02:02 kurz 18 s an, ohne Bitwechsel |

Bei einer Warmwasserladung während abgeschaltetem Heizkreis sollte nach der
K11-Logik nur M5 laufen (~37 W). Das ist noch nicht vorgekommen; es würde M5
erstmals einzeln messbar machen.

**16.12. 21:52–23:09 gesondert:** Einbau der Lüftersteuerung für M17; der
Betreiber hat dafür die Anlage mehrmals stromlos geschaltet. Phase A wechselt
in dieser Zeit rund 20-mal zwischen 85 und 10 W, jeweils auf wenige Sekunden
gleichzeitig mit Verlust bzw. Rückkehr des eBUS-Signals (ebusd `signal` off/on,
z. B. Pumpe aus 21:52:07 / Signal aus 21:52:25, Pumpe an 22:15:22 / Signal an
22:15:21). Kein Regelverhalten. Die 10 W auf Phase A blieben auch während der
Abschaltungen bestehen; sie gehören also nicht zum abgeschalteten Teil der
Anlage. Während des Signalverlusts bleiben die ebus-Werte auf ihrem letzten Stand.

## Zuordnung der Broadcast-Bits

Zeitversatz = Bitwechsel minus Leistungssprung, aus den HA-Zeitstempeln.

| Bit | Zuordnung | Beleg |
|---|---|---|
| `OperatingStatus_1100.heatingCircuitPumpEnable` | **Ausgang 6, Heizkreispumpe M4.1 oder M4.2** | Folgt allen 8 Abschalt-/Einschaltvorgängen seit 17.12. Ein: +7 … +70 s, aus: +3 … +56 s; einmal −31 s (18.12. 08:56:53, gleichzeitig Ende der Abluft-WP). |
| `OperatingStatus_1100.dhwLoadingStatus` | **Speicherladung einschließlich Pumpennachlauf, M5 (+ M4.2)** | Start: Bit +17 / +26 s nach dem Pumpensprung. Ende: Bit +3 … +73 s nach dem Pumpenstopp (Median 48 s, 9 Fälle ohne die Abschaltungen am 16.12.), nie vorher. |
| `OperatingStatus_1101.dhwLoadingStatus` | wie oben | meist ~10 s nach dem `1100`-Bit, einmal 70 s früher (16.12. 01:29). |
| `OperatingStatus_1100.sourcePumpEnable` | **kein eigener Verbraucher am Zähler** | 14 Flanken; meist im selben Telegramm wie `dhwLoadingStatus` bzw. `heatingCircuitPumpEnable`, deren Pumpensprung schon vorher liegt. Ohne gleichzeitige Pumpenumschaltung und ohne Verdichter (18.12. 08:59:01 aus, 09:09:42 an) ändert sich keine Phase. M3 auf Stufe III (~75 W) wäre deutlich sichtbar. |

Die Verzögerung von bis zu ~70 s spricht für ein Broadcast- oder
Übertragungsintervall. Für eine sekundengenaue Zuordnung reichen die HA-Zeiten
nicht.

**M3 (Solepumpe):** Kein eigener Sprung vor, nach oder unabhängig vom Lauf der
Erdwärmepumpe, auf keiner Phase. Sie schaltet offenbar gemeinsam mit deren
Verdichter und steckt in dessen Anlaufsprung (A ≈ +556 W, B ≈ +512 W,
C ≈ +420 W). Auf welcher Phase sie liegt, bleibt offen.

## Lüfter M17

Die Jetline-Lüftersteuerung (ESPHome, eigener Leistungssensor seit 18.12.2026)
bestätigt den Lüfter auf **Phase B**. Ohne Verdichter gilt
B = Lüfterleistung + 0…2 W über den ganzen Stellbereich. Bei 100 % sind es
22 W / ~26 var (cos φ ≈ 0,65); bei 0 % bleiben ~10 var Standby.

## Offene Abgleiche

1. Warmwasserladung bei `heatingCircuitPumpEnable = 0` abwarten: M5 einzeln
   messen und prüfen, ob M4.2 dann wirklich aus bleibt.
2. Den Zeitversatz der Bits mit einem ebusd-Mitschnitt (Telegrammzeiten)
   statt mit HA-Empfangszeiten bestimmen.
