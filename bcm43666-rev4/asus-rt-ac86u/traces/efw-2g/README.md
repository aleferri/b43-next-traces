# ASUS RT-AC86U: `efw-monitor-dbg` trace of the BCM43666 firmware on 2.4 GHz

`ap-2g.txt.gz` has the accesses the chip's own ARM makes to the watched
windows of the 2.4 GHz radio (`0000:01:00.0`), from the firmware's boot
through AP `up`s on channels 1, 6 and 11 at 20 MHz and 1+, 6- and 11- at
40 MHz. Captured on 2026-12-19. Device, firmware, method and the values set
to 0: `../../README.md`.

- 2025392 records, `seq` 0 to 0x1ee7cb, 28 gap records and one
  `# ring restarted` line (the first line).
- The 28 gaps are the 14 uploads of the two ucodes, skipped with
  `--skip-sel 0 --skip-sel 8`: 11150 words of the PSM's and 2380 of the
  PSM-X's each time. No record was dropped (`dropped 0` at the end).
- 1996398 records are in the d11 window and 28994 in the core wrapper
  window. None is in the VASIP or PMU window.
- 140 lines with value `--------`, the accesses whose register the tracer
  does not record: `STRH lr` to `d11+54a` and `LDR lr` from `d11+178`.
- hostapd ran with `hw_mode g`. HT capabilities were `[SHORT-GI-20]` at
  20 MHz and `[HT40+][SHORT-GI-20]` or `[HT40-][SHORT-GI-20]` at 40 MHz.
  This differs from the AP-344 trace: here the phy does not offer
  `RX HT40 SGI` on 2.4 GHz, so hostapd refused `[SHORT-GI-40]`.

## What is where

The first `seq` of a row is the ring head when the step started, as the
capture script logged it.

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `brcmfmac` init |
| 0x3f5 | phy moved into the network namespace |
| 0x161f2 | `txpower fixed 200`, then hostapd 1/20 |
| 0x4f520 | 130 s idle on 1/20 |
| 0xa02e8 | hostapd 6/20 |
| 0xdbd37 | hostapd 11/20 |
| 0x118f55 | hostapd 1+/40 |
| 0x174cd2 | hostapd 6-/40 |
| 0x1af799 | hostapd 11-/40 |
| 0x1ec8c0 | hostapd stops, to the end |

`b43trace split-trace --on chanspec` cuts it into `00-init-parziale` and
14 segments: `01` to `04` ch1-bw20, `05` and `06` ch6-bw20, `07` and `08`
ch11-bw20, `09` ch1-bw40, `10` ch1-bw20, `11` ch1-bw40, `12` and `13`
ch2-bw40 (6-, centre 4), `14` ch7-bw40 (11-, centre 9). The 1+/40 start
has an `up` on 1/20 between two on 1/40.

## Values set to 0

As `../../README.md` says, plus these counts:

- AMT data: 10468 values. Key table data: 7264 values.
- Template RAM data with a part of a router MAC address: 2806 values. SHM
  data with a part of a router MAC address: 42 values.
- SSID bytes: 686 copies in template RAM writes, 337 in SHM writes.
- The country code of the Country element: 686 copies in template RAM
  writes (1023 values).
- Values masked because of a 2-byte match: 6 reads of `d11+180`, and 25
  SHM reads (24 at `d11+164`, one at `d11+166`).
