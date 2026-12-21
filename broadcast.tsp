import "@ebusd/ebus-typespec";
import "./hautec.tsp";
using Ebus;
using Ebus.Num;
using Ebus.Dtm;
using Ebus.Str;
namespace hautec;

namespace Broadcast {

/** default *r */
model r {
}

/** default *b */
@passive 
@zz(BROADCAST)
model b {
}

/** default *w */
@write 
@zz(BROADCAST)
model w {
}

/** Date/Time Broadcast (eBUS service 07 00).
 * Payload uses D2B outside temperature, then BTI time (BCD seconds, minutes,
 * hours) and BDA date (BCD day, month, weekday, year). In test6,
 * 22:18:40 carries 22:18:18; 22:19:09 carries 22:17:47; and
 * 22:19:39 carries 22:18:17. In test7, 22:34:40 carries 22:24:18, while
 * 22:35:09 carries 22:34:47. This second capture shows the new time reaching
 * the controller after the setting on Remote2; the other terminal displayed
 * it at about 22:34:57. The write itself is not present in the raw capture.
 */
@passive 
@zz(BROADCAST)
@id(0x7, 0)
model DateTimeBroadcast {
/** Outside temperature */
@unit("°C")
outsideTemperature: D2B,
/** BCD seconds, minutes, hours (seconds first on the wire). */
time: BTI,
/** BCD day, month, weekday (Monday=01), year. */
date: BDA,
}
/** Identification (eBUS service 07 04). */
@inherit(r, b)
@ext(0x7, 0x4)
model Identification {
  data: IdentificationData;
}

/** Identification, write direction (eBUS service 07 04) */
@write 
@zz(BROADCAST)
@id(0x7, 0x4)
model IdentificationWrite {
}

/** Inquiry of Existence (eBUS service 07 FE) */
@write 
@zz(BROADCAST)
@id(0x7, 0xfe)
model InquiryOfExistence {
}

/** Sign of Life (eBUS service 07 FF) */
@passive 
@zz(BROADCAST)
@id(0x7, 0xff)
model SignOfLife {
}

/** Error Message (eBUS service FE 01) */
@passive 
@zz(BROADCAST)
@id(0xfe, 1)
model ErrorMessage {

@maxLength(10) 
error: STR,
}

/** Reset Status NM (eBUS service FF 00) */
@passive 
@zz(BROADCAST)
@id(0xff, 0)
model ResetStatusNM {
}

/** Reset Target Configuration NM (eBUS service FF 01) */
@passive 
@zz(BROADCAST)
@id(0xff, 1)
model ResetTargetConfigurationNM {
}

/** Failure Message NM (eBUS service FF 02) */
@passive 
@zz(BROADCAST)
@id(0xff, 0x2)
model FailureMessageNM {
}

/** Betriebsdaten des Reglers an den Feuerungsautomaten 1 */
@passive 
@zz(BROADCAST)
@id(0x5, 0xd)
model ToFAxSub {
  daten: RaumtemperaturdatenReglerAnFeuerungsautomat,
}

/** Operational Data: Betriebsdaten des Reglers an andere Regler (eBUS service 08 01) */
@passive 
@zz(BROADCAST)
@id(0x8, 1)
model OperationalData {
@unit("°C")
heatPumpReturnTemperature: D2B,
@unit("°C")
domesticHotWaterTemperature: D2B,
Emissionstest: UCH,
/** Always false on observed captures. */
BWR_Aktiv: onoff0,
PumpenFreigabeSperre: onoff1,
/** Standard label. Always false on observed captures. */
Kessel1InBetrieb: onoff2,
/** Canonical stage 1 enable field; same logical status candidate as
 * OperatingStatus_1100.systemStage1Enable. Not a measured compressor state. */
systemStage1Enable: onoff3,
/** Standard label; Always false on observed captures.
 * Use OperatingStatus_1100.dhwLoadingStatus / OperatingStatus_1101.dhwLoadingStatus as DHW output candidates. */
Ladepumpe: onoff4,
/** Standard label; Always false on observed captures. */
BW_Ladung: onoff5,
/** Standard label; Always false on observed captures. */
TBF_Connect: onoff6,
/** Same as heatPumpReturnTemperature. */
@unit("°C")
heatPumpReturnTemperature2: D2B,
}

/** Control commands from the master controller to other controllers (eBUS service 08 02). */
// eBUS Application Layer V1.6.1, section 3.4.3, p. 46 (seven payload bytes):
// https://www.stroimdom.com.ua/applications/core/interface/file/attachment.php?id=418507
// TEM/Hautec adds an eighth byte in ebusd.log; its meaning is not established.
// Leave it undecoded so both standard seven-byte and observed eight-byte frames work.
@passive
@zz(BROADCAST)
@id(0x8, 0x2)
model ControlCommands {
  /** Boiler target temperature (TK_target). */
  @unit("°C")
  boilerTargetTemperature: D2B,
  /** Domestic hot water target temperature. */
  @unit("°C")
  hotWaterTargetTemperature: D2B,
  /** Expected performance demand (L_exp): -100 = no deficiency; 0 = no target; 100 = maximum. */
  @unit("%")
  expectedPerformance: D1B,
  /** Number of the first burner control unit with an error (FA_no). */
  errorDevice: UCH,
  /** Manufacturer-specific error code (ERR). */
  errorCode: UCH,
}

// TEM-specific service 10 0A. Model names include the two selector bytes,
// not heating-circuit numbers. See docs/Broadcast-Messages.md for the migration map.
// Terminal hypotheses below: docs/Heating-Terminal-Analysis-2026-10-03.md.
// For selectors 11 00/11 01, payload indices include the two selector bytes:
// p2..3 = outside temperature, p4 = status A, p5 = status B; bit numbers are zero-based.
// These broadcasts normally arrive every 80 s, so short pulses can be missed.
// Operator verified: switched TEM outputs 7/8 unused; only N on block 8 is used.
// Renamed fields are listed in docs/Broadcast-Messages.md; no write command is added.
// Additional heating experiment: docs/Heating-Test-2026-10-03-test1.md.
// Log timestamps and controller time differ by about 9 min 12 s in test1.
/** Operating status and outside temperature; TEM selector 11 00. Flag meanings are only partly established. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x11, 0)
model OperatingStatus_1100 {
outsideTemperature: Temp,
/** Always false on observed captures. */
Bit0: onoff0,
/** Candidate: first-stage enable, possibly TEM 24 ("Verdichter 1").
 * Matches next FA1 05 03 SettingLevel > 0 in 1252/1257 pairs across eleven logs
 * (next response within 10 s). All five exceptions are in cooltest: bit already
 * set while FA1 reports 0%. Not a measured K1 contact or compressor current.
 * M17 relevance: TEM 24 reaches K1 through K4/K7; this bit cannot establish
 * that K1 is energized, especially when the cooling interlock inhibits K1. */
// Same logical status candidate as OperationalData.systemStage1Enable
// test1: 207/207 next-FA1 pairs agree; still no physical contact measurement.
systemStage1Enable: onoff1,
/** Candidate: second-stage enable, possibly TEM 26 ("WEZ 1-2", contact 25-26).
 * Matches next FA1 05 03 SettingLevel == 100 in 1255/1257 pairs across eleven
 * logs; one timing mismatch each in ebusd.log and cool6. Earlier five-log
 * comparison was 376/376. See heating-output/stage-candidates.csv.
 * Per schematic, TEM 26 supplies KT15 and its contact feed; HK2+ / TEM 15
 * controls Y1. KT15 then switches K3 and, through K3, source pump M3.
 * Loss of TEM 26 can stop K3 before the KT15 off-delay expires (600 s until
 * 2026-12-21, about 20 min since; docs/WP2-Takten-KT15-2026-12-20.md).
 * Remains set during the inferred DHW cooling pause in cool3: not a K3/current
 * measurement, not a direct M17 status, and not proof of physical TEM 26 state. */
// test1: 207/207 next-FA1 pairs agree. Remains set before, during and after
// the inferred 12:09-12:19 sole-WP run; cannot by itself report that run.
stage2Enable: onoff2,
/** Candidate: source/heat-pump pump enable, possibly TEM 3 (source pump/fan).
 * Matches next FA1 05 03 uwp in 1250/1257 pairs. The approximately one-minute
 * run-on differs from Running's approximately 15-minute heating-pump run-on.
 * M17 relevance: schematic supply is TEM 3 AND closed K1 contact 31-34.
 * Bit3 alone does not report M17. Bit1 AND Bit3 is also unvalidated: it omits
 * K4/K7 interlocks, actual K1 contact state and asynchronous/stale bus samples.
 * Need synchronized TEM 3, K1 and fan-current observations before using a
 * derived M17 state for software control. M3 is instead switched by K3. */
// test1: this bit and all 2073 FA1 uwp samples stay set, including the
// 12:33-12:45 FA1 level-0 pause. This capture cannot identify M17 current.
sourcePumpEnable: onoff3,
/** Always false on observed captures. */
Bit4: onoff4,
/** Always false on observed captures. */
Bit5: onoff5,
/** Always false on observed captures. */
Bit6: onoff6,
/** Candidate: heating-circuit pump enable, possibly TEM 6 (not compressor run).
 * On 2026-09-27, FA1 level falls to 0 at 07:02:53 and uwp clears at 07:03:49;
 * this bit stays set through 07:16:11 and clears by 07:17:31, consistent with
 * 07-03 = 15 min. Per schematic, TEM 6 feeds M4.1/M4.2 through K11 selection.
 * Does not distinguish those pumps, prove flow, or describe M17. Compare
 * P01_20_HK1 and physical TEM 6; terminal assignment remains unmeasured. */
heatingCircuitPumpEnable: onoff7,
/** Candidate: DHW loading actuator/run-on status, possibly TEM 13 (M5).
 * Also compare OperatingStatus_1101.dhwLoadingStatus. In cool3, first cleared samples follow DHW
 * target reduction by about 3 min, consistent with configured run-on and
 * 80 s sampling. TEM 13 (M5) versus TEM 11 (K11 selection) remains unresolved;
 * neither actual pump current nor a safe K11/M17 state follows from this bit. */
dhwLoadingStatus: onoff0,
/** Legacy name; not established as a second DHW valve or another terminal. */
dhwLoadingStatus2: onoff1,
/** New candidate: FA2 stage-active indication, NOT the physical sole-WP.
 * test1: B & 0x04 agrees with next FA2 05 03 SettingLevel == 100 in 207/207
 * pairs within 10 s (maximum separation 7.844 s). FA2 rises at 12:04 and
 * 13:33, whereas inferred sole-WP starts are about 12:09 and 14:20.
 * Physical actuator assignment remains open; not an M17 indication. */
fa2StageActive: onoff2,
Bit11: onoff3,
Bit12: onoff4,
Bit13: onoff5,
Bit14: onoff6,
}

/** Temperature values; TEM selector 10 00. Individual sensor assignments remain provisional. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x10, 0)
model TemperatureValues_1000 {
/** Legacy name: TWV, supported by direct 00-07 WP reads in cool8:
 * all 24 nearest-time pairs agree within 0.1 K (max separation 0.770 s).
 * The local sensor list assigns TWV and THV1 to input 47;
 * this is not a proven cooling-flow temperature during DHW.
 * Nearly equal to floorHeatingFlowTemperature, but the two transmitted words can differ. */
@unit("°C") heatPumpFlowTemperature: Temp,
/** Heat pump return temperature */
@unit("°C") heatPumpReturnTemperature: Temp,
/** Legacy name: THV1 candidate, sharing input 47 with TWV in the local
 * sensor list. Not an independent measured floor-heating flow by name alone.
 * Keep the separate wire value; differences up to 0.3 K occur in the logs. */
@unit("°C") floorHeatingFlowTemperature: Temp,
b1: Byte,
b2: Byte,
@unit("°C") domesticHotWaterTemperature: Temp,
}

/** Operating status and outside temperature; TEM selector 11 01. Includes the confirmed FB2 mixer-close indication. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x11, 1)
model OperatingStatus_1101 {
@unit("°C") outsideTemperature: Temp,
Flag0: onoff0,
Flag1: onoff1,
Flag2: onoff2,
Flag3: onoff3,
Flag4: onoff4,
/** Candidate: HK2 mixer-open indication, possibly TEM 15 / KT15 input Y1.
 * Joint comparison of bits 5/6 with P01_21_HK2 (+100/0/-100) matches 105/105
 * pairs in cool6/8/9/10 (max time gap 1.819 s); mostly steady +100 states.
 * In pulsed cool4/5, 11/34 pairs disagree at gaps up to 6.649 s; timing is a
 * possible explanation, not proven. See heating-output/mixer-candidates.csv.
 * No physical mixer is documented: KT15 holds K3 with its off-delay (600 s
 * until 2026-12-21, about 20 min since) only while supplied by TEM 26. This is not a K3 or M17 running indication. */
// test1: nearest direct comparisons within 10 s match 178/191; short pulses
// produce 13 disagreements even at about 1.7 s separation. An entire
// standby open/close cycle at 12:09 (controller noon) is missed by the 80 s
// broadcasts. An open command is not necessarily a space-heating request:
// anti-seizure operation is a strong explanation for that standby cycle.
Flag5: onoff5,
/** Operator-confirmed FB2 "mixer close" indication; not a valve-position
 * measurement or an electrically verified TEM 16 state. TEM 16 is unused
 * in the schematic: this bit neither directly stops K3 nor retriggers KT15.
 * A clear bit does not imply mixer-open; compare Flag5 and P01_21_HK2. */
Mixer_Close: onoff6,
/** Candidate: logical HK2 pump/activity including run-on. test1: set from
 * 14:21:04 through 15:23:44; first clear at 15:25:04, after approximately
 * 15 min of direct mixer-close readings. Physical TEM 8 is unconnected;
 * this is not M4.2 current, a confirmed terminal state, or M17 status. */
Flag7: onoff7,
/** DHW loading/run-on candidate corresponding to OperatingStatus_1100.dhwLoadingStatus.
 * Physical TEM 13 (M5) versus TEM 11 (K11) not distinguished; not proof that
 * the air-source compressor or M17 is running. */
dhwLoadingStatus: onoff0,
Bit1: onoff1,
/** Candidate corresponding to OperatingStatus_1100.fa2StageActive / FA2 stage activity.
 * test1: 205/207 next-FA2 pairs agree within 10 s; two transition samples
 * agree with the preceding FA2 state instead. No physical output proven. */
fa2StageActive: onoff2,
Bit3: onoff3,
Bit4: onoff4,
Bit5: onoff5,
Bit6: onoff6,
Bit7: onoff7,
b2: Byte,
b3: Byte,
b4: Byte,
b5: Byte,
}

/** Temperature values; TEM selector 10 01. Individual sensor assignments remain provisional. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x10, 1)
model TemperatureValues_1001 {
/** Legacy name: TWV candidate; same physical-assignment caveats as TemperatureValues_1000.heatPumpFlowTemperature. */
@unit("°C") heatPumpFlowTemperature: Temp,
n1: Zehntel,
/** Legacy name: matches 00-02 HK2 (THV2, input 43) in all 20 nearest-time
 * pairs in ebusd.cool4.log (max separation 6.634 s). Operator locates this
 * sensor at the ground-source heat-pump inlet; do not equate it with input 48. */
groundSourceInletTemperature: Temp,
n2: Zehntel,
/** software water temperature */
@unit("°C") domesticHotWaterTemperature: Temp,
}

/** Minute counter and partly unknown status data; TEM selector 11 02. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x11, 0x2)
model TimeAndStatus_1102 {
b1: Byte,
b2: Byte,
minutes: UIN,
/** HK1 effective state (test3-5): 01 = heating/day, 00 = setback/night, 04 = off (standby, summer, manual). */
operatingState: Byte,
/** HK1 operating mode as 03-50: 0 standby, 1 automatic, 2 heating, 3 setback, 4 summer, 5 manual. */
operatingMode: Byte,
b5: Byte,
/** HK1 clock program coding: 1 + 2 * program (program 1/2/3 -> 01/03/05); 01 in other modes. */
timeProgram: Byte,
}

/** Partly unknown controller data; TEM selector 10 02. The legacy bit-field interpretation is unverified. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x10, 0x2)
model ControllerData_1002 {
Bit0: onoff0,
Bit1: onoff1,
Bit2: onoff2,
Bit3: onoff3,
Bit4: onoff4,
Bit5: onoff5,
Bit6: onoff6,
/** Legacy bit interpretation: 10 02 appears to contain numeric words.
 * Not a validated DHW flag; use the 11 00/11 01 candidates for comparison. */
BWR_Aktiv: onoff7,
Bit8: onoff0,
/** Legacy name only; no established DHW/cooling/terminal semantics. */
BWR_Aktiv_not_Cooling: onoff1,
Bit10: onoff2,
Bit11: onoff3,
Bit12: onoff4,
Bit13: onoff5,
Bit14: onoff6,
Bit15: onoff7,
}

/** Minute counter and partly unknown status data; TEM selector 11 03. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x11, 0x3)
model TimeAndStatus_1103 {
/** Always 0 */
@maxLength(2)
ign: IGN,
/** Minutes since Monday 00:00; checked against 07 00 and 30 00 captures (docs/FB-Initialization.md). */
minutes: UIN,
/** HK2 effective state, as TimeAndStatus_1102.operatingState: 01 = heating/day, 00 = setback/night, 04 = off. */
operatingState: Byte,
/** HK2 operating mode as 03-50 (see TimeAndStatus_1102.operatingMode). */
operatingMode: Byte,
/** Always 0 */
ign2: IGN,
/** HK2 clock program coding: 1 + 2 * program (see TimeAndStatus_1102.timeProgram). */
timeProgram: Byte,
}

/** Temperature targets and partly unknown values; TEM selector 10 03. Circuit assignments remain provisional. */
@passive 
@zz(BROADCAST)
@id(0x10, 0xa, 0x10, 0x3)
model TemperatureTargets_1003 {
n1: Zehntel,
n2: Zehntel,
heatingCircuitTargetTemperature: Temp,
n3: Zehntel,
/** Service water target temperature */
@unit("°C")
hotWaterTargetTemperature: Temp,
}

enum Values_manufacturer {
  Dungs: 0x06,
  FH_Ostfalia: 0x0f,
  TEM: 0x10,
  Lamberti: 0x11,
  CEB: 0x14,
  Landis_Staefa: 0x15,
  FERRO: 0x16,
  MONDIAL: 0x17,
  Wikon: 0x18,
  Wolf: 0x19,
  RAWE: 0x20,
  Satronic: 0x30,
  ENCON: 0x40,
  Kromschroeder: 0x50,
  Eberle: 0x60,
  EBV: 0x65,
  Graesslin: 0x75,
  ebm_papst: 0x85,
  SIG: 0x95,
  Theben: 0xa5,
  Thermowatt: 0xa7,
  Vaillant: 0xb5,
  Toby: 0xc0,
  Weishaupt: 0xc5,
  ebusd_eu: 0xfd,
}

}
