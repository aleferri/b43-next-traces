# ASUS RT-AC86U: `efw-monitor-dbg` trace of the BCM43664 firmware on 5 GHz

`ap-5g.txt.gz` has the accesses the chip's own ARM makes to the watched
windows of the 5 GHz radio (`0001:01:00.0`), from the firmware's boot
through AP `up`s on channels 36, 40, 44 and 48 at 20 MHz, 36+ and 44+ at
40 MHz and 36 at 80 MHz. Captured on 2026-12-19, with the same firmware,
patched image and method as `../../../../bcm43666-rev4/asus-rt-ac86u/traces/efw-2g`.
Device, firmware, method and the values set to 0:
`../../../../bcm43666-rev4/asus-rt-ac86u/README.md`.

- 2356662 records, `seq` 0 to 0x23f5d5, and 32 gap records.
- The 32 gaps are the 16 uploads of the two ucodes, skipped with
  `--skip-sel 0 --skip-sel 8`: 11150 words of the PSM's and 2380 of the
  PSM-X's each time. No record was dropped (`dropped 0` at the end).
- 2326962 records are in the d11 window and 29700 in the core wrapper
  window, most of them at 0x18101000. None is in the VASIP or PMU window.
- 159 lines with value `--------`, the accesses whose register the tracer
  does not record: `STRH lr` to `d11+54a` and `LDR lr` from `d11+178`.
- There is no `# ring restarted` line. `seq` starts at 0, at the same
  first access as in the 2.4 GHz trace.
- hostapd ran with `hw_mode a`. HT capabilities were `[SHORT-GI-20]` at
  20 MHz and `[HT40+][SHORT-GI-20][SHORT-GI-40]` at 40 and 80 MHz; 80 MHz
  added 802.11ac with `[SHORT-GI-80]`. Only channels 36 to 48, no DFS.

## What is where

The first `seq` of a row is the ring head when the step started, as the
capture script logged it.

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `brcmfmac` init |
| 0x417 | phy moved into the network namespace |
| 0x17fbf | `txpower fixed 200`, then hostapd 36/20 |
| 0x548ee | 130 s idle on 36/20 |
| 0xae4bc | hostapd 40/20 |
| 0xed3e5 | hostapd 44/20 |
| 0x12caf2 | hostapd 48/20 |
| 0x1692e9 | hostapd 36+/40 |
| 0x1aa90f | hostapd 44+/40 |
| 0x1eb1be | hostapd 36/80 |
| 0x23d319 | hostapd stops, to the end |

`b43trace split-trace --on chanspec` cuts it into `00-init-parziale` and
15 segments: `01` to `04` ch36-bw20, `05` and `06` ch40-bw20, `07` and
`08` ch44-bw20, `09` and `10` ch48-bw20, `11` and `12` ch36-bw40, `13`
and `14` ch44-bw40, `15` ch36-bw80.

## Values set to 0

As the board README says, plus these counts:

- AMT data: 12036 values. Key table data: 8304 values.
- Template RAM data with a part of a router MAC address: 2904 values. SHM
  data with a part of a router MAC address: 46 values.
- SSID bytes: 708 copies in template RAM writes, 347 in SHM writes.
- The country code of the Country element: 708 copies in template RAM
  writes (1055 values).
- Values masked because of a 2-byte match: 10 reads of `d11+180`, and 18
  SHM reads at `d11+164`.
