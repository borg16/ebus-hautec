# Pumpenschaltung aus der Leistungsmessung, 15.–18.12.2026

Quelle: Shelly Pro 3EM im Zuleitungskreis der Wärmepumpenanlage, Wirkleistung,
Spannung, Strom und Leistungsfaktor je Phase, aufgezeichnet von Home Assistant
mit etwa 1 s Auflösung. Dazu die ebusd-Broadcastwerte aus `OperatingStatus_1100`
und `OperatingStatus_1101` sowie Leistung und Sollwert der Jetline-Lüftersteuerung
(M17). Ausgewertet: 15.12.2026 00:00 bis 18.12.2026 ~21:20. Zeiten sind
Home-Assistant-Empfangszeiten (Europe/Berlin). Es wurden keine Anlagenparameter
verändert.

**Nachtrag 19.12.2026:** Die Aufzeichnung von Spannung, Strom und
Leistungsfaktor ist beendet (26.11.–19.12.2026). Für die Pumpen genügt die
Wirkleistung, weil sie praktisch keine Blindleistung beitragen. Die
Phasenwirkleistung wird weiter mit ~1 s aufgezeichnet und täglich archiviert,
seit 19.12. zusammen mit `heatingCircuitPumpEnable`, `dhwLoadingStatus` und
`sourcePumpEnable` (rückwirkend ab 04.12.). Home Assistant bildet die Pumpen
jetzt aus diesen Bits ab (siehe [Abbildung in Home Assistant](#abbildung-in-home-assistant)).
Für M4.2 ergibt die Auswertung 04.–18.12. im Mittel **5,5 h/Tag Lauf ohne
Erdwärmeverdichter** (siehe [M4.2 ohne Erdwärmeverdichter](#m42-ohne-erdwärmeverdichter)).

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

## M4.2 ohne Erdwärmeverdichter

Auswertung 04.–18.12.2026 aus dem Archiv (`dhwLoadingStatus = 1` und
`heatingCircuitPumpEnable = 1`, Erdwärmeverdichter an Phase C > 200 W):

| | Mittel je Tag | Spanne |
|---|---|---|
| M4.2 läuft (Warmwasserladung) | 9,3 h | 5,9–13,3 h |
| davon ohne Erdwärmeverdichter | 5,5 h | 2,9–8,6 h |

- Plausibilisiert an Phase A (10., 14. und 17.12.): In Ladezeiten ganz ohne
  Verdichter liegt A zu 82 % bei 120–140 W (M5 + M4.2) und zu 14 % bei
  80–100 W (Bit fällt nach dem Nachlaufende verspätet, siehe Bit-Tabelle).
- Ladezeit ganz ohne Verdichter gab es an diesen Tagen nur 0,4 h. Die 5,5 h
  entfallen also fast vollständig auf Speicherladung durch die Abluft-WP,
  während M4.2 Heizwasser durch die stehende Erdwärmepumpe fördert.
- Elektrisch sind das bei ~75 W rund **0,4 kWh/Tag**. Ob der Umlauf über M4.2
  bei stehender Erdwärmepumpe hydraulisch etwas bewirkt (Wärmeverteilung im
  Heizkreis), ist damit nicht beurteilt.
- Die Zeiten beruhen auf den Broadcast-Bits und sind daher um deren Versatz
  (bis ~70 s je Flanke) ungenau.

**Vorhaben des Betreibers:** M4.2 abschalten, solange die Erdwärmepumpe nicht
läuft. Nachweis am Zähler: Während einer Warmwasserladung ohne
Erdwärmeverdichter sollte Phase A von ~124 auf ~49 W (10 W + M5) fallen bzw.
mit laufender Abluft-WP um 75 W niedriger liegen; beim Start der Erdwärmepumpe
käme dann eine zusätzliche Flanke von +75 W auf Phase A hinzu.

## Abbildung in Home Assistant

Stand 19.12.2026, Paket `waermepumpe_kompressoren.yaml`. Die Pumpenzustände
sind aus den Broadcast-Bits **abgeleitet, nicht gemessen**; sie bilden die
heutige Schaltlogik ab und laufen daher den Bits um bis zu ~70 s nach.

| Pumpe | Bedingung | Leistung |
|---|---|---|
| M4.1 | `heatingCircuitPumpEnable = 1` und `dhwLoadingStatus = 0` | 75 W (gemessen) |
| M4.2 | `heatingCircuitPumpEnable = 1` und `dhwLoadingStatus = 1` | 75 W (aus Summe) |
| M5 | `dhwLoadingStatus = 1` | 37 W (gemessen) |
| M3 | Erdwärmeverdichter läuft (Phase C > 200 W) | im Verdichtersprung enthalten |

- Laufzeiten je Pumpe werden dauerhaft als Langzeitstatistik gezählt.
- Die Energieaufteilung des Zählers ist damit: Abluft-WP, Erdwärmepumpe
  (einschließlich M3), Lüfter M17 (eigener Sensor), Pumpen M4.1/M4.2/M5,
  Rest ≈ 10 W Steuerelektronik. Dieselben Pumpenwerte gehen in die Grundlast
  von Phase A ein, aus der die Leistung der Abluft-WP berechnet wird.
- Wird die Schaltung von M4.2 geändert (siehe oben), muss die Bedingung für
  M4.2 angepasst werden; sonst wird der Abluft-WP während der Ladung ohne
  Erdwärmepumpe 75 W zu wenig zugerechnet.

## Offene Abgleiche

1. Warmwasserladung bei `heatingCircuitPumpEnable = 0` abwarten: M5 einzeln
   messen und prüfen, ob M4.2 dann wirklich aus bleibt. Bis 19.12.2026 ~13:00
   nicht vorgekommen: Seit 18.12. 21:05 blieb das Bit durchgehend auf 1.
2. Den Zeitversatz der Bits mit einem ebusd-Mitschnitt (Telegrammzeiten)
   statt mit HA-Empfangszeiten bestimmen.
3. Nach der geplanten Änderung an M4.2: Laufzeiten und Phase A mit dem
   Zeitraum 04.–18.12. vergleichen.
