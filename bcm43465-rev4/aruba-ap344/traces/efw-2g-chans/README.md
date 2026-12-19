# Aruba AP-344: the firmware on the other 2.4 GHz channels and at more power

`ap-2g-chans.txt.gz` is a second `efw-monitor-dbg` trace of radio 1 with
the stock firmware 10.28.2, taken on 2026-12-18 with the same patched
image, module and method as `../efw-2g`. It has the states that
`../efw-2g` does not have: channels 2 to 10 at 20 MHz, the 40 MHz pairs
on the centres 5 to 8 and the other sideband of 3, 8 and 9, and steps of
the TX power. Device, firmware, method and the values set to 0:
`../../README.md`.

- 5326820 records, `seq` 0 to 0x51483b, and 88 gap records. No record
  was dropped. The first line is a record: there is no
  `# ring restarted` line.
- The gaps are the 44 ucode uploads (two at each start), skipped with
  `--skip-sel 0 --skip-sel 8`: 11150 and 2380 words each time.
- 5258269 records are in the d11 window and 68551 in the core wrapper
  window. None is in the VASIP or PMU window.
- 438 lines have the value `--------`: 387 `STRH lr` to `d11+54a` and 51
  `LDR lr` from `d11+178`.
- hostapd ran the 20 MHz states with `[SHORT-GI-20]` and the 40 MHz states
  with `[HT40+]` or `[HT40-]` and `[SHORT-GI-20]`. The starts with
  `[SHORT-GI-40]` failed in hostapd and wrote no chanspec.

## Steps

The `seq` of a step is the ring head when it started. Power steps are
`iw ... set txpower fixed`; the firmware reported 13 dBm for 14 and 17.

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `brcmfmac` init |
| 0x177a1 | hostapd 2/20 at 2 dBm |
| 0x50184, 0x899c7, 0xc316d, 0xfcf14, 0x1370ed, 0x1700d7, 0x1a82ca, 0x1e08da | hostapd 3, 4, 5, 6, 7, 8, 9 and 10 at 20 MHz |
| 0x219923 - 0x21bdcc | eight 40 MHz starts with `[SHORT-GI-40]`: they fail, the radio stays on 10/20 |
| 0x21bdcd | hostapd 6/20 |
| 0x254b35, 0x25b95c, 0x261f4e, 0x2685e1, 0x26f61b | 6/20 at 5, 8, 11, 14 and 17 dBm |
| 0x27590a | hostapd 1/20, at 13 dBm |
| 0x2b1040 | hostapd 11/20, at 13 dBm |
| 0x2ec7d9 | 6- with `[SHORT-GI-40]`: fails; then the power goes back to 2 dBm |
| 0x2ee4c8, 0x326745, 0x35fc61, 0x399b7b, 0x3d48b0 | hostapd 3+, 4+, 5+, 6+ and 7+ at 40 MHz |
| 0x40d2f3, 0x446ceb, 0x480dcb, 0x4bb534 | hostapd 5-, 10-, 11- and 6- at 40 MHz |
| 0x4f3e30, 0x4fa441, 0x4fff32, 0x505e5d, 0x50c648 | 6-/40 at 5, 8, 11, 14 and 2 dBm |
| 0x5123ab - 0x51483b | hostapd stops, to the end |

As in `../efw-2g`, each start has two uploads, an `up` on the old
chanspec, an `up` on the new one, and one calibration.

## Values set to 0

As `../../README.md` says, with these counts:

- AMT data: 34044 values. Key table data: 22864 values.
- Template RAM data with a part of an AP MAC address: 6612 values. SHM
  data with a part of an AP MAC address: 185 values.
- SSID bytes: 1600 copies in template RAM writes, 779 in SHM writes.
- The country code of the Country element: 1600 copies in template RAM
  writes (2379 values).
- Register values masked because of a 2-byte match: 11 reads of
  `d11+180`.
