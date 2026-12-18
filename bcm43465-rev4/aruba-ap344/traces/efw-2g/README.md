# Aruba AP-344: `efw-monitor-dbg` trace of the BCM43465 firmware on 2.4 GHz

`ap-2g.txt.gz` has the accesses the chip's own ARM makes to the watched
windows of radio 1, from the firmware's boot through AP `up`s on channels
1, 6 and 11 at 20 MHz and 1+, 6- and 11- at 40 MHz. Captured on
2026-12-18. Device, firmware, method and the values set to 0: `../../README.md`.

- 2231374 records, `seq` 0 to 0x220c69, and 28 gap records. No record
  dropped. The file starts with `# ring restarted`.
- The gaps are the 14 uploads of the two ucodes, skipped with
  `--skip-sel 0 --skip-sel 8`: 11150 words of the PSM's and 2380 of the
  PSM-X's each time, the ucode 1128.17924.
- 2194713 records are in the d11 window and 36661 in the core wrapper
  window, most of them at 0x18101000 and 0x18102000. None is in the
  VASIP or PMU window.
- 139 lines with value `--------`, the accesses whose register the tracer
  does not record: 117 `STRH lr` to `d11+54a` and 22 `LDR lr` from
  `d11+178`.
- hostapd ran the 20 MHz states with `[SHORT-GI-20]`, the 40 MHz states
  with `[HT40+]` or `[HT40-]` and `[SHORT-GI-20]`.

## What is where

Each hostapd start gives two uploads and two `up`s: first on the old
chanspec, then on the new one. An `up` runs from its chanspec write (SHM
0x00a0) to the next MAC enable. The calibration runs from the MAC suspend
before its first PHY 0x380 command to the MAC enable after its last; each
has 20 TX IQ/LO commands. Idle and stop ranges are the ring heads when
the step started.

| `seq` | |
|---|---|
| 0x0 - 0x178af | firmware boot and `brcmfmac` init; uploads at 0x39 and 0x5f6; attach chanspec 0x1001 at 0x1442 |
| 0x178b0 | hostapd 1/20: uploads 0x17a1d, 0x255ee; `up` 0x1001 at 0x189d1 - 0x251e7; `up` 0x1001 at 0x265a2 - 0x32da0; calibration 0x34774 - 0x411f2 |
| 0x50e8e - 0xa1e2d | 130 s idle on 1/20 |
| 0xa1e2d | hostapd 6/20: uploads 0xa3a5d, 0xb164c; `up` 0x1001 at 0xa4a11 - 0xb1214; `up` 0x1006 at 0xb2600 - 0xbed5f; calibration 0xc0736 - 0xccdbc |
| 0xdb4df | hostapd 11/20: uploads 0xdd25b, 0xeae39; `up` 0x1006 at 0xde20f - 0xeaa12; `up` 0x100b at 0xebded - 0xf8556; calibration 0xf9f2d - 0x1067b9 |
| 0x117ba5 - 0x11985a | hostapd 11/20 stops; three 40 MHz starts with `[SHORT-GI-40]` fail in hostapd; no chanspec write |
| 0x11985b | hostapd 1+/40: uploads 0x1199c8, 0x1275b8; `up` 0x100b at 0x11a97c - 0x12717f; `up` 0x1803 at 0x12856c - 0x134d22; calibration 0x13675a - 0x1433fc |
| 0x152d96 | hostapd 6-/40: uploads 0x154c04, 0x16283f; `up` 0x1803 at 0x155bb8 - 0x162401; `up` 0x1904 at 0x1637f3 - 0x16ffa4; calibration 0x1719de - 0x17e8b0 |
| 0x18c458 | hostapd 11-/40: uploads 0x18e20c, 0x19be25; `up` 0x1904 at 0x18f1c0 - 0x19ba05; `up` 0x1909 at 0x19cdd9 - 0x1a9586; calibration 0x1aafc1 - 0x1b7c6b |
| 0x1c8ae6 - 0x21ef4f | 130 s idle on 11-/40 |
| 0x21ef50 - 0x220c69 | hostapd stops, to the end |

`b43trace split-trace --on chanspec` cuts it into `00-init-parziale` and
13 segments, `01-up-ch1-bw20` to `13-up-ch7-bw40` (the low channel of
the 40 MHz block, so 6- is `ch2` and 11- is `ch7`).

## Values set to 0

As `../../README.md` says, plus these counts:

- AMT data: 10464 values. Key table data: 7264 values.
- Template RAM data with a part of an AP MAC address: 3582 values. SHM
  data with a part of an AP MAC address: 75 values.
- SSID bytes: 880 copies in template RAM writes, 434 in SHM writes.
- The country code of the Country element: 880 copies in template RAM
  writes (1314 values). There is no Country element in the SHM writes.
- Register values masked because of a 2-byte match: 18 reads of
  `d11+180` and one of `d11+17c`.

## Notes

- Each start has one calibration, after its `up` on the new chanspec.
  No calibration ran in the two idles.
- 40 MHz states are on channels 1, 6 and 11 only (centres 3, 4 and 9),
  one run each. A value that changes between states may be measured, not
  set per channel.
