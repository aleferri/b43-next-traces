# Aruba AP-344: the firmware on 5 GHz at more TX power

`ap-5g-power.txt.gz` is an `efw-monitor-dbg` trace of radio 0 (5 GHz)
with the stock firmware 10.28.2, taken on 2026-12-21. The image, module
(b43-next-trace-tools `f3ed9ba`, ring magic `EFM2`) and patch options are
those of `../efw-5g` (ring 0x311f20). Device, firmware and the values set
to 0: `../../README.md`.

It has TX power steps (`iw ... set txpower fixed`) on a running AP, and a
new hostapd start at the highest step, at 20, 40 and 80 MHz.

- 2363230 records, `seq` 0 to 0x240f7d. The first line is
  `# ring restarted`.
- 32 gap records. 28 are the 14 ucode uploads, skipped with
  `--skip-sel 0 --skip-sel 8` (11150 and 2380 words each). 4 say that 6
  records were dropped: 3 around the first `up`, 3 in the last minute.
- 134 lines have the value `--------`.
- The phy stayed in the root network namespace (no netns on this image).
  Country: `iw reg set RO` before any TX. hostapd: `country_code=RO`,
  WPA2, an empty accept list, `noscan`, 802.11ac.
- The beacons carried the firmware's own country code, not RO. It is set
  to 0 like any other country code.
- `ap-5g-power-steps.log` is the step log of the run. Its `head` value
  is the ring head (= `seq`, decimal) when the step started.

## Steps

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `brcmfmac` init |
| 0x1859b | 2 dBm, then hostapd 48/20 (chanspec 0xd030) |
| 0x52e11, 0x598de, 0x60911, 0x6703a, 0x6de8d | 48/20 at 5, 8, 11, 14 and 17 dBm |
| 0x74804 | hostapd 48/20 again, at the 17 dBm setting |
| 0xb13f7, 0xb8469 | 2 dBm, then hostapd 48-/40 (0xd92e) |
| 0xf89ba, 0x10071f, 0x10872c, 0x111607 | 48-/40 at 8, 11, 14 and 17 dBm |
| 0x1194f1 | hostapd 48-/40 again, at the 17 dBm setting |
| 0x15ad61, 0x163b68 | 2 dBm, then hostapd 36/80 (0xe02a, centre 42) |
| 0x1b27cd, 0x1bd836, 0x1c8cbb, 0x1d45c6 | 36/80 at 8, 11, 14 and 17 dBm |
| 0x1e02bb | hostapd 36/80 again, at the 17 dBm setting |
| 0x232b00 | 2 dBm |
| 0x23edcb - 0x240f7d | hostapd stops, to the end |

A new hostapd start at the 17 dBm setting gave 13 dBm in `iw`; the steps
on a running AP did not lower it. 149-161 could not be used: the
firmware refused those chanspecs at the AP start on this board.

## Values set to 0

As `../../README.md` says. At capture: 20038 lines by `mask2.py` (AMT,
key table, MAC fragments), 739 MAC parts near them and 1074 SSID values
by `scrub.py`, 720 Country elements by `ccscrub.py`, and 29 SHM reads
with a 2-byte MAC pair (as `maskpairs.py`).
