# Aruba AP-344: the firmware as a station on 44/160, with TX headers

Three `efw-monitor-dbg` traces of radio 0 (5 GHz) with the stock firmware
10.28.2, taken on 2026-12-22. The radio was a station (WPA2-PSK) and joined
an AP of another vendor with its primary channel on 44, at 160 MHz (36 to
64). The AP was not under test; it did its own radar check. Device and
firmware: `../../README.md`.

They add two things to
`../../../../bcm43664-rev4/asus-rt-ac86u/traces/efw-5g-sta160` (the same
firmware on the RT-AC86U, primary 36): the TX headers of 160 MHz frames,
and another primary channel (chanspec 0xea32 instead of 0xe832).

## Image and run

- Tracer: b43-next-trace-tools commit `06d0bdc` (branch `efw-txd`, in the
  fork nemethhh/b43-next-trace-tools, not yet upstream), image and module.
  `patch_fw.py --d11 0x18001000 --watch 0x18400000:19 --watch
  0x18100000:15 --watch 0x18000600:9 --skip-sel 0 --skip-sel 8 --records
  16384 --block 0x400000 --txd --txd-copy 164`. Module: `ring=0x312960
  d11=0x18001000 pci=0000:01:00.0`.
- `brcmfmac` with `roamoff=1`. `iw reg set RO`, then 2 dBm (`iw ... set
  txpower fixed 200`) before the join. One cold boot for each run.
- Each run: join, a few seconds of light traffic (short raw frames to the
  AP), disconnect.

| file | firmware power save | `seq` of the switch to 0xea32 (join; stay) | frame copies | with 160 MHz as first rate |
|---|---|---|---|---|
| `sta-44-160-1.txt.gz` | on (default of `brcmfmac`) | 0x516b8; 0x78b43 | 123 | 36 |
| `sta-44-160-2.txt.gz` | off | 0x515f8 (one stay) | 397 | 30 |
| `sta-44-160-3.txt.gz` | off | 0x516c0; 0x78afe | 402 | 31 |

- Records: 557827, 467891 and 580891. No record, descriptor or frame copy
  was dropped. The 8 gap records of each file are the 4 ucode uploads.
- Run 1: the link died when the traffic began. Until the firmware's null
  frame with the power save bit, every frame that wants an ACK got one,
  after it none.

## What it shows

- TX header of a 160 MHz frame: bandwidth code 3 in bits 15:14 of PHY word
  0 (0xc3c7; 80 MHz 2, 40 MHz 1, 20 MHz 0), RF cores 0xf in bits 9:6. VHT
  frames of 80, 40 and 20 MHz have cores 0x3, legacy frames 0xf.
- An RTS before every 160 MHz frame. The second rate block is VHT 20 MHz,
  MCS 0.
- PHY 0x030f is 0x8040 on 0xea32.
- The idle TSSI word of core 0 (PHY 0x0645) is 0x021a to 0x021c at 20 MHz
  and 0x0287 at 160 MHz. The firmware keeps 0x0287 after the switch back
  to 20 MHz. Then its TX power estimates (PHY 0x0640, 0x0840) fall from
  0x08 to 0x00 and 0x01.
- After the switch to 160 MHz and before the calibration there, the
  estimates of the four cores are 0x22 to 0x2b, then 0x26 to 0x34. The
  target is 0x08.

## Limits

One primary channel, one AP, 2 dBm. The TX statuses of the 160 MHz frames
are for one frame each, but for one of 11 frames in run 1. So there is
little here about A-MPDUs. The trace does not show which width went out:
the rate may have fallen back to 20 MHz.

## Values set to 0

As `../../README.md` says. No Country element was found. The MAC addresses
used: the radio's own and the AP's; before publication also those of the
other devices nearby.

- At capture: `mask2.py`, `scrub.py` and `ccscrub.py`, and the SHM values
  with a 2-byte MAC pair.
- Before publication: 21, 20 and 36 more object values and 9 words of
  template RAM in each file.
- One TX status word in run 2 matched a MAC address by chance and is 0 too.
- The tracer writes 0 for every address of the 802.11 header in its frame
  copies (checked in all 922 copies). No frame body is copied.

## Use

`b43trace mmio2ops --format efw` of the upstream repo reads the access
lines and skips the `# txd`, `# txcopy` and `# txbytes` lines. The tracer's
README describes them.
