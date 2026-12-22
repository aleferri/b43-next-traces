# ASUS RT-AC86U: the firmware joins a 160 MHz AP as a station

Three `efw-monitor-dbg` traces of the 5 GHz radio (`0001:01:00.0`,
BCM43664) with the stock firmware 10.28.2, taken on 2026-12-21/22 (UTC).
The radio was a station (`wpa_supplicant`, WPA2-PSK) and joined an AP of
another vendor that runs at 160 MHz. The AP was not under test; it did
its own radar check. Device, board file, firmware and the values set to
0: `../../../../bcm43666-rev4/asus-rt-ac86u/README.md`.

## Image and run

- Image: `patch_fw.py` (b43-next-trace-tools commit `dbbc642`, branch
  `efw-heap-search`, in the fork nemethhh/b43-next-trace-tools, not yet upstream) with the options of
  `../efw-5g`. No time or DMA records. Module of commit `36d7d37`
  (ring magic `EFM3`), loaded with `ring=0x312c40 d11=0x18001000
  pci=0001:01:00.0`.
- `iw reg set RO`, then 2 dBm (`iw ... set txpower fixed 200`) before
  any join. Each join: start `wpa_supplicant`, wait for CONNECTED, 5
  IPv6 link-local pings, 15 s idle, stop (deauth).
- `sta-160-steps.log` is the step log. `head` is the ring head (= `seq`,
  decimal). Lines with `22:..` / `23:..` are router time (UTC).

| file | boot | AP channel | joins | `seq` of the switch to the join chanspec |
|---|---|---|---|---|
| `sta-160-1.txt.gz` | 1 | 36/160 (36-64) | 1, 2 | 0xe832 at 0x37499; join 2: 0x13c878 (ASSOC-REJECT), 0x14be28 |
| `sta-160-2.txt.gz` | 2 | 36/160 | 3 | 0xe832 at 0x374bb |
| `sta-160-3.txt.gz` | 3 | 100/160 (100-128) | 4, 5 | 0xe06a at 0x50feb, 0x82baf (join 4), 0xecec2, 0x11f030 (join 5) |

- On 36 the firmware joined at 160 MHz: `iw` showed width 160 MHz,
  centre 5250 MHz, TX VHT MCS 8-9 NSS 2 at 160 MHz. The join is a channel
  switch on the running interface (0xd024 to 0xe832), not a full `up`.
- After each join on 36 the firmware visited 20 MHz chanspecs of other
  channels. For boot 3, `brcmfmac` was loaded with
  `roamoff=1`, and no such visit came after CONNECTED.
- On 100 the firmware joined at 80 MHz (0xe06a, centre 106), both times.
- Records: 4043167, 2078779 and 1378125; no record dropped. Each ucode
  upload is a gap record (11150 and 2380 words skipped).

## Values set to 0

As the board README says (AMT, key table, MAC fragments, SSID). The MAC
addresses used: the radio's own and the BSSIDs of the AP. At capture,
`mask2.py` changed 7954, 4997 and 7546 lines, `scrub.py` 9, 5 and 11
values, and 13, 10 and 0 SHM reads with a MAC pair were set to 0. At
publication `maskpairs.py` set 10, 4 and 30 more SHM values to 0. There
was no Country element.
