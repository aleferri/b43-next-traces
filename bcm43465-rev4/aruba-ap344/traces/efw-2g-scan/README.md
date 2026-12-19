# Aruba AP-344: the firmware as a station, in passive scans on 2.4 GHz

`sta-2g-scan.txt.gz` is an `efw-monitor-dbg` trace of radio 1 with the
stock firmware 10.28.2, taken on 2026-12-18 with the same patched image,
module and method as `../efw-2g`. Here the radio is a station, not an
access point: it does passive scans of channels 1 to 11 and joins no
network. So it has the firmware's channel changes inside a scan. Device,
firmware, method and the values set to 0: `../../README.md`.

- 1203317 records, `seq` 0 to 0x125c80, and 12 gap records. No record
  was dropped. The first line is a record.
- The gaps are the 6 ucode uploads, skipped with `--skip-sel 0
  --skip-sel 8`: 11150 and 2380 words each time.
- 1196571 records are in the d11 window and 6746 in the core wrapper
  window. None is in the VASIP or PMU window.
- 45 lines have the value `--------`: `STRH lr` to `d11+54a`.

## Steps

The `seq` of a step is the ring head when it started. Each scan is
`iw dev ... scan freq 2412 ... 2462 passive` at 2 dBm.

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `brcmfmac` init |
| 0x486 | the phy moves to its own network namespace |
| 0x1790c | the power set to 2 dBm, then passive scan 1 of channels 1 to 11 |
| 0x68b93 | passive scan 2 |
| 0xb9dba | passive scan 3 |
| 0x10afe7 | passive scan of channel 6 alone |
| 0x125c81 | the interface down; the end |

Before and after a scan the radio is on 1/20. In a scan the firmware
changes the chanspec to 2, 3, ..., 11 and then goes back to 1. The change back to 1 is a full switch (about 20100 PHY,
radio and table operations). The changes inside the scan are lighter
(about 16700): they do not load the RX gain tables again and set the
AGC only once.

## Values set to 0

As `../../README.md` says, with these counts:

- AMT data: 3252 values. Key table data: 1024 values.
- Template RAM data with a part of a MAC address of the board: 18 values.
  SHM data with a part of a MAC address of the board: 21 values.
- No SSID and no Country element are written: the station joined no
  network and sent no beacon.
