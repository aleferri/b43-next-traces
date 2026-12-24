# Aruba AP-344: radio 1 on 5 GHz, no TX power reading

`ap-5g-radio1.txt.gz` is an `efw-monitor-dbg` trace of radio 1
(`0001:01:00.0`) with the stock firmware 10.28.2, taken on 2026-12-23.
Radio 1 is the 2.4 GHz radio of this board, but the chip and the board
data have 5 GHz too. The firmware started an AP on 36/20. Device and
firmware: `../../README.md`.

It was made to see if the firmware can read radio 1's TX power on 5 GHz.
b43-next cannot. The trace shows that this firmware does not either.

## Image and run

- Tracer: b43-next-trace-tools commit `06d0bdc` (branch `efw-txd`, in the
  fork nemethhh/b43-next-trace-tools, not yet upstream), image and module.
  `patch_fw.py --d11 0x18001000 --skip-sel 0 --skip-sel 8 --records 16384
  --block 0x400000 --watch 0x18000000:12 --watch 0x18006000:12 --watch
  0x18100000:15 --txd --txd-copy 164`. Module: `ring=0x312960
  d11=0x18001000 pci=0001:01:00.0`.
- So ChipCommon (0x18000000) and GCI (0x18006000) are in this trace. The
  VASIP is not watched.
- The board's device tree limits radio 1 to 2.4 GHz
  (`ieee80211-freq-limit`), and `brcmfmac` obeys that. A small test module
  took the property out of the running tree.
- `iw reg set RO`, 2 dBm (`iw ... set txpower fixed 200`). hostapd on
  36/20, WPA2, an accept list. No station joined.
- The AP was on the air for about 5 s. A receiver heard it at -37 to -36
  dBm, too loud for 2 dBm, so the run was stopped.
- 329483 records, `seq` 0 to 0x50712, none dropped. The 8 gap records are
  the 4 ucode uploads.

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `brcmfmac` init (chanspec 0x1001 from 0x60e0) |
| 0x1cb54 | hostapd start |
| 0x1f609 | first `up` on 36/20 (0xd024) |
| 0x2f206 - 0x3bcab | calibration |

## What it shows

The TX power target is 0x08 on each core (PHY 0x0646 and the same of the
other cores). In these registers the low byte is the estimate, and bits
14:8 are the gain entry of the loop.

| `seq` | PHY 0x0640 | 0x0840 | 0x0a40 | 0x0c40 |
|---|---|---|---|---|
| 0x2f206 | 0xb20a | 0xb202 | 0xb202 | 0xb202 |
| 0x3c2e0 | 0xb30a | 0xaf02 | 0xaf02 | 0xaf02 |
| 0x3d625 | 0xb80a | 0xa002 | 0xa002 | 0xa002 |

- The gain entries move, the estimates do not.
- The idle TSSI words (PHY 0x0645, 0x0845, 0x0a45, 0x0c45) are measured as
  exactly 0x0200 on all four cores. In `../efw-5g` radio 0 has other
  values there, different for each core (0x0200 only in 2 of 108 writes,
  both on core 0).

Not shown: why. One boot, one channel, one width, no fixed gain.

## Values set to 0

As `../../README.md` says, with the MAC addresses of the board, of the
home network's devices and of the APs nearby:

- 162 words of template RAM and 63 SHM values (MAC parts, the SSID, the
  Country element), 278 AMT values, 12 key table values, and 6 values of
  the object selects 9 and 0xb with a MAC pair. 9 more template words.
- All data of the UART in ChipCommon (0x18000300): 5006 values. It is the
  text of the firmware's console. It held no address or name, but it is
  not needed here.
