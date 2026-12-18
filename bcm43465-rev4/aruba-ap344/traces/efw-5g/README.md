# Aruba AP-344: `efw-monitor-dbg` trace of the BCM43465 firmware on 5 GHz

`ap-5g.txt.gz` has the accesses the chip's own ARM makes to the watched
windows of radio 0, from the firmware's boot through AP `up`s on channels
36, 40, 44 and 48 at 20 MHz, 36+ and 44+ at 40 MHz and 36 at 80 MHz.
Captured on 2026-12-18, with the same firmware, patched image and method
as `../efw-2g`, as a 5 GHz reference for it. Device, firmware, method and
the values set to 0: `../../README.md`.

- 2556427 records, `seq` 0 to 0x270229, and 31 gap records.
- 30 gaps are the 15 uploads of the two ucodes, skipped with
  `--skip-sel 0 --skip-sel 8`: 11150 words of the PSM's and 2380 of the
  PSM-X's each time, the ucode 1128.17924.
- One gap record, in slot 0x1e60d3, says 3 records were dropped there.
  It is inside a PHY read loop of the calibration after the 44+/40 `up`.
  The tracer's wait for the reader reached its limit (0x400000 polls)
  once, there. No other record is lost.
- 2525446 records are in the d11 window and 30981 in the core wrapper
  window, most of them at 0x18101000 and 0x18102000. None is in the
  VASIP or PMU window.
- 145 lines with value `--------`, the accesses whose register the tracer
  does not record: 126 `STRH lr` to `d11+54a` and 19 `LDR lr` from
  `d11+178`.
- There is no `# ring restarted` line. `seq` starts at 0, at the same
  first access as in `../efw-2g`.
- hostapd ran with `hw_mode a` and 802.11ac. HT capabilities were
  `[SHORT-GI-20]` at 20 MHz and `[HT40+][SHORT-GI-20][SHORT-GI-40]` at 40
  and 80 MHz. Only channels 36 to 48, no DFS.

## What is where

As in `../efw-2g`: a hostapd start gives two uploads and two `up`s, on the
old chanspec and then on the new one, and one calibration after the
second `up`. The 36/80 start is different: one upload and one `up` only
(cause unknown). Calibrations have 20 TX IQ/LO commands at 20 and 40 MHz
and 84 at 80 MHz.

| `seq` | |
|---|---|
| 0x0 - 0x1871c | firmware boot and `brcmfmac` init; uploads at 0x39 and 0x563; attach chanspec 0xd024 at 0x13af |
| 0x1871d | hostapd 36/20: uploads 0x1888a, 0x273f2; `up` 0xd024 at 0x1983e - 0x26fe9; `up` 0xd024 at 0x283a6 - 0x35b31; calibration 0x3748a - 0x43c0a |
| 0x52cfb - 0x9d966 | 130 s idle on 36/20 |
| 0x9d967 | hostapd 40/20: uploads 0x9f788, 0xae368; `up` 0xd024 at 0xa073c - 0xadf42; `up` 0xd028 at 0xaf31c - 0xbca16; calibration 0xbe369 - 0xcb8ab |
| 0xda47e | hostapd 44/20: uploads 0xdc392, 0xeaf60; `up` 0xd028 at 0xdd346 - 0xeab48; `up` 0xd02c at 0xebf14 - 0xf9612; calibration 0xfaf6b - 0x107c2d |
| 0x11829a | hostapd 48/20: uploads 0x119f35, 0x128b22; `up` 0xd02c at 0x11aee9 - 0x1286ef; `up` 0xd030 at 0x129ad6 - 0x1371da; calibration 0x138b31 - 0x1457f9 |
| 0x154a76 | hostapd 36+/40: uploads 0x156841, 0x1653c9; `up` 0xd030 at 0x1577f5 - 0x164fb0; `up` 0xd826 at 0x16637d - 0x173b44; calibration 0x175504 - 0x18265e |
| 0x192aa9 | hostapd 44+/40: uploads 0x19491d, 0x1a34c2; `up` 0xd826 at 0x1958d1 - 0x1a3098; `up` 0xd82e at 0x1a4476 - 0x1b1b9f; calibration 0x1b355f - 0x218386 (see below) |
| 0x223560 | hostapd 36/80: upload 0x223fae; `up` 0xe02a at 0x224f62 - 0x2327d6; calibration 0x2341fb - 0x24b220 |
| 0x25fd4d - 0x270229 | hostapd stops, to the end |

The first `seq` of a row is the ring head when the step started. The last
status read of the capture saw the head at 0x26497d. The records after it
probably came while the reader still ran, before it was stopped.

`b43trace split-trace --on chanspec` cuts it into `00-init-parziale` and
14 segments, `01-up-ch36-bw20` to `14-up-ch36-bw80`.

## Values set to 0

As `../../README.md` says, plus these counts:

- AMT data: 10480 values. Key table data: 6224 values.
- Template RAM data with a part of an AP MAC address: 3081 values. SHM
  data with a part of an AP MAC address: 105 values.
- SSID bytes: 666 copies in template RAM writes, 328 in SHM writes.
- The country code of the Country element: 338 copies in template RAM
  writes (338 values). There is no Country element in the SHM writes.
- Register values masked because of a 2-byte match: 1280 reads of
  `d11+2b0`, 693 writes of `d11+2a4`, 92 reads of `d11+180`, one read of
  `d11+17c` and one write of `d11+0a4`.

## Known anomalies

- The calibration after the 44+/40 `up` is not normal. Its 20 commands
  read PHY 0x380 about 5000 times each; in the 36+/40 calibration it is
  about 600 times. It reads PHY 0x270 about 72500 times (36+/40: 378).
  The 3 dropped records are in it. The cause is not known. Do not use it
  as a reference.
