# Telegraf-Konfiguration für die ebus-Daten

Kopie der ebus-bezogenen Dateien aus `/etc/telegraf/telegraf.d/` auf `raspi`,
Stand 20.12.2026. Telegraf liest die MQTT-Nachrichten von ebusd
(`tcp://127.0.0.1:1883`) und schreibt sie über `outputs.influxdb` aus
`/etc/telegraf/telegraf.conf` nach VictoriaMetrics (`http://127.0.0.1:8428`,
Datenbank `telegraf`). Die Hauptkonfiguration und die Dateien anderer
Datenquellen liegen nicht hier.

| Datei | Inhalt |
|---|---|
| [ebusd.conf](ebusd.conf) | MQTT-Eingang für `ebusd/Broadcast/#`, `ctrl`, `FA1/2`, `Burner1/2`, `Remote1/2`, `Signals`; `json`-Parser, Metrikname `ebus`. Ergibt die Metriken `ebus_<feld>_value` mit Label `topic`. |
| [ebusd_onoff.conf](ebusd_onoff.conf) | Starlark-Prozessor für `ebus`: bildet `"on"`/`"off"` auf 1/0 ab und verwirft alle übrigen Textwerte. |
| [ebusd_neu.conf](ebusd_neu.conf) | Ältere `json_v2`-Eingänge (`ebusd/Broadcast/Status0b`, `ebusd/ctrl/Betriebsstunden_*`, `ebusd/Remote/+`), Metrikname `ebus2`. Diese Topics liefern zurzeit keine Daten. |

## On/Off-Bits

Seit Commit `ef7405a` (19.12.2026) veröffentlicht ebusd Einzelbits als
`"on"`/`"off"`. Der `json`-Parser verwirft Textwerte, deshalb setzt
`ebusd.conf` `json_string_fields = ["*"]`, und `ebusd_onoff.conf` wandelt sie
wieder in Zahlen um. Ohne beide Dateien fehlen alle Bits in VictoriaMetrics;
siehe [WP2-Takten-KT15](../docs/WP2-Takten-KT15-2026-12-20.md#lücke-in-victoriametrics).

## Einspielen

```sh
cp telegraf/ebusd*.conf /etc/telegraf/telegraf.d/
sudo systemctl restart telegraf
```

Danach prüfen, ob ein Bit wieder ankommt (Broadcasts etwa alle 80 s):

```sh
curl -s 'http://raspi:8428/api/v1/query' \
  --data-urlencode 'query=last_over_time(ebus_stage2enable_value[3m])'
```

Änderungen auf dem Rechner hier nachziehen und umgekehrt; die Dateien
sollten mit `/etc/telegraf/telegraf.d/` übereinstimmen.
