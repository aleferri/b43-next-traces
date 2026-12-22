# Aruba AP-344: power save of a station that scans, Asus firmware 10.10.122.20

`ap-5g-ps.txt.gz` is a part of an `efw-monitor-dbg` trace of radio 0
(5 GHz), taken on 2026-12-22. It shows how the FullMAC firmware handles
one station (an Intel laptop, `iwlwifi`) that goes to power save for its
own background scans, with and without traffic. Device: `../../README.md`.

## Firmware, tracer, board file

- Firmware: the Asus 4366c0 image 10.10.122.20 (r683106, FWID
  01-9cc0c14d), from the ASUS RT-AC86U firmware (Merlin 386.14_2). Not the
  10.28.2 of the other traces in this folder. Only its register accesses
  are here; the image is not.
- Tracer: EFM3 version of b43-next-trace-tools (`patch_fw.py` of commit
  `dbbc642`, branch `efw-heap-search`; module of commit `36d7d37`; both
  in the fork nemethhh/b43-next-trace-tools, not yet upstream). Options: `--d11 0x18001000 --watch
  0x18400000:19 --watch 0x18100000:15 --skip-sel 0 --skip-sel 8 --records
  16384 --block 0x400000 --clock pmccntr --tick 100000 --txd --txd-max
  256 --txd-copy 164 --hot d11+0x12c:count:4096 --hot
  d11+0x230:count:4096`. Ring 0x310f80.
- Board file: the AP-344's, with `1:ccode=AU` and `1:dhdhdr=0`.
- `brcmfmac`: with this image the AP-344's `brcmfmac` sent data frames
  without their LLC/SNAP header. A test build with patch
  `887-brcmfmac-llcsnap` of github.com/Daaboulex/asus-rt-ac86u (it writes
  the header when the firmware sets shared flag bit 21) fixed this, and
  was used for the run.

## Run

- `iw reg set RO`, 2 dBm. hostapd on 149/80 (centre 155), WPA2, an
  accept list with the one station.
- The station had power save off in its own profile and no background
  scan. Rounds of 10 s: `iperf3 -R` at 30 Mbit/s or at full rate (`F`),
  pings only (`idle`), and `+scan`: the station runs `iw dev wlan0 scan
  trigger` 3 s into the round (each scan took 4.1-4.3 s).
- `ap-5g-ps-marks.log`: one line per mark (`dbg*` = a short check of
  the AP before the run, `join`, each round's start, scan and end,
  `left`). `head` is the ring head (= `seq`) at the mark. `c2` is the
  station's clock.
- Ring: about 5.44 million records, no record dropped.

## What is in the file

Only the records of `d11+020 030 084 0a4 0c0 120 124 128 130 134 140 144
148 160 164 166 170-17c 180 184 224 2a4` and all `#` lines (`# time`,
`# txd`, `# txcopy`, `# txbytes`, `# hot`, `# gap`). The other records
were left out at capture time. `seq` is the ring slot. `d11+12c` is
summed up in the `# hot` lines.

Set to 0:

- `d11+144` and `d11+148` (the PMQ address, `B43_MMIO_PMQ_ADDR_LO/HI` in
  b43-next), all values.
- `d11+134` (template RAM data), all values. So the beacon and TIM
  contents are not in the file.
- `d11+164` / `d11+166` for every object select except SHM (select 1).
  So the AMT (select 4), key table (select 0xc) and select 7 words are 0.
- SHM data values that hold 2 bytes of a MAC address of the AP:
  73 values, with `maskpairs.py`.
- The tracer writes 0 for every address of the 802.11 header in its frame
  copies (checked: all address fields are 0 in all 254574 copies). No
  frame body is copied.

## Use

`b43trace mmio2ops --format efw` of the upstream repo reads the access
lines and skips the EFM3 lines; the tracer commit `36d7d37` turns them
into MARK lines.
