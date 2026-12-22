# ASUS RT-AC86U: the Asus firmware 10.10.122.20 as a 5 GHz AP on 36-48 and 149-161

`ap-5g.txt.gz` is an `efw-monitor-dbg` trace of the 5 GHz radio
(`0001:01:00.0`, BCM43664) with the router's own Asus firmware, taken on
2026-12-22. Firmware, image, tracer and AP method are those of
`../../../../bcm43666-rev4/asus-rt-ac86u/traces/efw-2g-asus-fw` (same
image). Device and the values set to 0:
`../../../../bcm43666-rev4/asus-rt-ac86u/README.md`.

- Board file: the router's own with `1:ccode=AU` and `1:regrev=0`. With
  US and RO this firmware does not allow 149-161 on this board.
- hostapd: `hw_mode a`, 802.11n and 802.11ac, `country_code=RO`, 2 dBm,
  about 22 s per state, beacons only. 80 MHz with centre 42 or 155.
- States, in order: 36/20, 48/20, 36+/40, 36/80 (as in `../efw-5g`),
  then 149/20, 153/20, 157/20, 161/20, 149+/40, 157+/40, 149/80, 153/80,
  157/80, 161/80. All started with no `brcmfmac` error. Nothing on
  52-144.
- 3449935 records, `seq` 0 to 0x34a48a, no record dropped. 30 ucode
  uploads skipped (10902 and 2448 words each).
- `ap-5g-steps.log` is the step log (`head` = ring head = `seq`,
  decimal).

| chanspec | `seq` of the `up` on it |
|---|---|
| 0xd024 (36/20) | 0x2735f |
| 0xd030 (48/20) | 0x5fa78 |
| 0xd826 (36+/40) | 0x977c6 |
| 0xe02a (36/80) | 0xd4e59 |
| 0xd095 (149/20) | 0x122160 |
| 0xd099 (153/20) | 0x1567c5 |
| 0xd09d (157/20) | 0x18ac4e |
| 0xd0a1 (161/20) | 0x1bf661 |
| 0xd897 (149+/40) | 0x1f43be |
| 0xd89f (157+/40) | 0x228636 |
| 0xe09b (149/80) | 0x25d957 |
| 0xe19b (153/80) | 0x29cfe2 |
| 0xe29b (157/80) | 0x2dc30e |
| 0xe39b (161/80) | 0x31b3d3 |

Values set to 0 at capture: 40797 lines by `mask2.py`, 705 MAC parts and
979 SSID values by `scrub.py`, 662 Country elements by `ccscrub.py`, 4
SHM reads with a MAC pair. At publication `maskpairs.py` set 5 more SHM
reads to 0.
