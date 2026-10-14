# TEM broadcast names (service 10 0A)

The eight messages use descriptive English model names. Their hexadecimal
suffixes are the two payload selector bytes in wire order, not heating-circuit
numbers. All eight definitions are passive broadcasts to `FE`.

| Previous name | Current name | Selector | Naming evidence |
| --- | --- | --- | --- |
| `Status0a` | `OperatingStatus_1100` | `11 00` | Outside temperature and partly understood status bytes. |
| `Status0b` | `TemperatureValues_1000` | `10 00` | Temperature values; exact sensor assignments remain partly provisional. |
| `Status1a` | `OperatingStatus_1101` | `11 01` | Outside temperature and status bytes, including the confirmed FB2 mixer-close indication. |
| `Status1b` | `TemperatureValues_1001` | `10 01` | Temperature values and unknown words. |
| `Status2a` | `TimeAndStatus_1102` | `11 02` | Minute counter and HK1 status. |
| `Status2b` | `ControllerData_1002` | `10 02` | Controller data; exact interpretation remains open. |
| `Status3a` | `TimeAndStatus_1103` | `11 03` | Minute counter and HK2 status. |
| `Status3b` | `TemperatureTargets_1003` | `10 03` | Temperature targets and partly unknown values. |

These are project names inferred from the current decoding and local evidence,
not official TEM command names. The message rename changes ebusd paths and
therefore MQTT topics. Consumers must migrate, for example from
`ebusd/Broadcast/Status0a` to `ebusd/Broadcast/OperatingStatus_1100`.
Archived logs retain the names recorded when they were captured.

Several fields were also renamed to use the same English name where broadcasts
carry the same or probably the same property. Shared names include
`outsideTemperature`, `dhwLoadingStatus`, `fa2StageActive`,
`heatPumpFlowTemperature`, `heatPumpReturnTemperature`,
`domesticHotWaterTemperature`, `hotWaterTargetTemperature`, `minutes`,
`operatingState`, `operatingMode`, and `timeProgram`. The dedicated
[migration document](Broadcast-Rename-Migration.md) explains consumer impact;
the confidence notes are in [Broadcast-Property-Groups.md](Broadcast-Property-Groups.md).
The decoding offsets and data types were not changed.

### Field rename map

Field names in generated ebusd CSV files are lowercased by the emitter, so
`outsideTemperature` appears as `outsidetemperature` in the CSV/MQTT field
path. Fields not listed here keep their previous names.

| Message | Previous field | Current field |
| --- | --- | --- |
| `DateTimeBroadcast` | `ta` | `outsideTemperature` |
| `OperationalData` | `tr_hp` / `tb` / `Kessel2InBetrieb` / `tr_hp2` | `heatPumpReturnTemperature` / `domesticHotWaterTemperature` / `systemStage1Enable` / `heatPumpReturnTemperature2` |
| `OperatingStatus_1100` | `ta` / `Bit1` / `Bit2` / `Bit3` / `Running` / `BWR_Ventil` / `BWR_Ventil2` / `Bit10` | `outsideTemperature` / `systemStage1Enable` / `stage2Enable` / `sourcePumpEnable` / `heatingCircuitPumpEnable` / `dhwLoadingStatus` / `dhwLoadingStatus2` / `fa2StageActive` |
| `TemperatureValues_1000` | `tf_hp` / `tr_hp` / `tf_hc` / `tb` | `heatPumpFlowTemperature` / `heatPumpReturnTemperature` / `floorHeatingFlowTemperature` / `domesticHotWaterTemperature` |
| `OperatingStatus_1101` | `ta` / `BWR_Aktiv` / `Bit2` | `outsideTemperature` / `dhwLoadingStatus` / `fa2StageActive` |
| `TemperatureValues_1001` | `tf_hp` / `tr` / `tb` | `heatPumpFlowTemperature` / `groundSourceInletTemperature` / `domesticHotWaterTemperature` |
| `TimeAndStatus_1102` | `Mins` / `b3` / `b4` / `b6` | `minutes` / `operatingState` / `operatingMode` / `timeProgram` |
| `TimeAndStatus_1103` | `Mins` / `b5` / `b6` / `b4` | `minutes` / `operatingState` / `operatingMode` / `timeProgram` |
| `TemperatureTargets_1003` | `TF_HC_target` / `TB_target` | `heatingCircuitTargetTemperature` / `hotWaterTargetTemperature` |

The names are supported by [broadcast.tsp](../broadcast.tsp), CRC-checked logs,
and the [confirmed display observation](Heating-Control-Analysis.md#nachbeobachtung-anzeigebit-bestätigt-wiederkehrende-zu-impulse).
That observation confirms one indication bit in `11 01`, not the meaning of
the whole block or a physical terminal state. Block `10 02` still appears to
contain numeric values rather than independent flags, so `ControllerData_1002`
does not assert semantics for its legacy bit fields.

Regenerate the ebusd CSV definitions after a schema change with:

```sh
npm run build:csv
```

## Shared input candidate for heatPumpFlowTemperature and floorHeatingFlowTemperature (2026-09-30)

The legacy `TemperatureValues_1000.heatPumpFlowTemperature` and `TemperatureValues_1000.floorHeatingFlowTemperature` fields are separate words
in selector `10 00`, not two proven independent sensors. The local
[sensor list](../input/soll_und_istwerte.md) assigns TWV (00-07) and THV1
(00-02 HK1) to input 47. In `ebusd.cool3.log`, 60 of 72 CRC-valid frames
contain identical values; the remaining differences are at most 0.3 K.
Across all three cooling logs, 309 of 339 frames are identical, with a
maximum difference of 0.3 K. Internal update timing or processing could
explain differences; neither mechanism has been established.

The operator's proposed location near handwritten R3 at the HWAL heat
exchanger in `input/hydraulik.png` fits the warm values during simultaneous
DHW preparation and cooling. Physical sensor placement is not confirmed.
In particular, neither legacy name proves a cooling-flow temperature or an
independent floor-heating supply measurement during DHW preparation.
Keep both decoded values as separate fields. The new name
`floorHeatingFlowTemperature` does not prove an independent floor-heating
sensor. See the [cooling analysis](Cooling-Test-2026-09-30.md)
for the per-log comparison and limits of the R3 hypothesis.

## TemperatureValues_1001.groundSourceInletTemperature compared with direct HK2 reads (cool4, 2026-09-30)

The third temperature word after selector `10 01`, now named
`TemperatureValues_1001.groundSourceInletTemperature`, matches direct `00-02 HK2` reads in all 20 nearest-time pairs
in `ebusd.cool4.log`. Maximum separation is 6.634 s; each pair is exactly
equal at 0.1 °C resolution. This supports the THV2/input-43 assignment.
The operator places input 43 at the ground-source heat-pump inlet; the exact
pipe/medium still needs clarification. It is distinct from the input-48
return value. All 47 direct HK2 reads between 23:40:00 and 23:51:32 are 22.0 °C
while input-48 return and WE1 demand vary. This validates the observed value
mapping, not the complete sensor calibration or firmware control role.

Only the field name changed; its offset and type remain unchanged. See the
[cool4 analysis](Cooling-Test-2026-09-30-cool4.md) and
[comparison CSV](../cooling4-output/HK2_candidate_1001-comparison.csv).

## OperatingStatus_1100.stage2Enable: second-stage status candidate (cool5, 2026-10-01)

`OperatingStatus_1100.stage2Enable` is mask 0x04 of the first status byte after the outside
temperature in selector `11 00` (payload offset 4, including selector).
In all 376 CRC-valid status samples across `cool`, `cooltest`, `cool3`,
`cool4`, and `cool5`, it is set exactly when the following FA1 `05 03`
reply reports 100 %. Maximum separation: 4.797 s. At nine samples near
edges, it already reflects the next level rather than the preceding one.
This strongly supports a second-stage active/enable status interpretation;
the official firmware meaning and physical output mapping are not established.

The roughly 80 s sampling interval misses entire 40 s phases in `cool5`.
Do not infer pulse lengths from a held-last-value plot. In the earlier
DHW/cooling pause around 15:21–15:33 in `cool3`, all nine status samples
still have this bit set, matching FA1=100 despite the electrical evidence
for a stopped cooling compressor. It is not a compressor-run measurement.
The field is now named `stage2Enable`; its wire definition is unchanged.
See the [comparison and evidence](Cooling-Test-2026-10-01-cool5.md).

### Timing qualification from cool6 (2026-10-01)

The next-FA1 comparison matches 66 of 67 new OperatingStatus_1100 samples. At 20:00:07.153
(line 14843), Bit2 is still 1; the next FA1 update at 20:00:12.820 is already
50 %. That sample matches the preceding 100-% phase. The exact next-message
rule observed in the earlier five logs is therefore not universal and does
not establish a guaranteed advance indication. The stage-status interpretation
remains plausible. See the [cool6 analysis](Cooling-Test-2026-10-01-cool6.md).

## Direct confirmation of TemperatureValues_1000.heatPumpFlowTemperature by 00-07 (cool8, 2026-10-02)

All 24 nearest-time pairs of `TemperatureValues_1000.heatPumpFlowTemperature` and direct `00-07 WP`
(selector `08 04`) differ by at most 0.1 K; 18 are exactly equal, maximum
time separation 0.770 s. This directly supports the TWV assignment.
There are 386 valid direct 00-07 reads, median interval 4.984 s. The value
can reach its minimum tens of seconds after a stage reduction, so a later
minimum must not be treated as the instantaneous switch-off temperature.
The rename does not change the wire decoding. See the
[cool8 analysis](Cooling-Test-2026-10-02-cool8.md).
