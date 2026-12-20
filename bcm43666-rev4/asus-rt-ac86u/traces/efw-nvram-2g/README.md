# ASUS RT-AC86U: `efw-monitor-dbg` traces of the BCM43666 firmware with NVRAM variants (2.4 GHz)

Each file is one firmware boot of the 2.4 GHz radio (`0000:01:00.0`) with
one board NVRAM variant, then two AP `up`s. The goal was to see which NVRAM
keys change which register writes. Captured on 2026-12-19 and 2026-12-20.

Device, firmware, patched image and the values set to 0:
`../../README.md`. Firmware, patch options, module and ring (`0x311f20`) are
the same as for `../efw-2g`.

## Steps of each run

1. The variant is copied over the board NVRAM file
   (`brcmfmac4366c-pcie.asus,rt-ac86u.txt`), then the PCI device is bound to
   `brcmfmac` (firmware boot).
2. The phy goes into its own network namespace. `txpower fixed 200` (2 dBm).
3. hostapd on channel 1, `[SHORT-GI-20]`.
4. hostapd on channel 1, `[HT40+][SHORT-GI-20]`. The firmware writes
   chanspec 0x1803, then `iw` shows 20 MHz again.
5. hostapd stops, the device is unbound.

hostapd: `hw_mode g`, WPA2, an empty accept list, `noscan`. The 5 GHz radio
was unbound during these runs.

`<run>-steps.log` is the log of the capture script. `head` is the next `seq`
at the start of each step. The time is the router's clock, which was wrong.
No run dropped a record (`dropped 0` in every step). The gap records are the
ucode uploads, skipped as in `../efw-2g` (11150 and 2380 words each time).
A `# ring restarted` line means that the firmware was loaded again, and
`seq` starts at 0 again after it. In `A0r` this happens after the first
0x406 records.

## Runs

NVRAM: `../../nvram/base.txt` (the board's own file) and, per run, the keys
in `../../nvram/variants.txt`. Base values: `0:boardflags4=0x108`,
`0:sw_rxchain_mask=0xb`, `0:sw_txchain_mask=0xb`, `0:rxchain=0xf`,
`0:rxgains2gtrisoa0..3=7`.

| run | change from base | used for |
|---|---|---|
| `A0`, `A0r`, `R0` | none | control, and run-to-run noise |
| `A10`, `A11`, `A15` | `0:boardflags4` = 0x10a, 0x10c, 0x100 | bit 8 set |
| `A7`, `A12` | `0:boardflags4` = 0xe, 0x008 | bit 8 clear |
| `R1` | `0:sw_rxchain_mask=0x7` | core 3 is left out instead of core 2 |
| `R2` | `0:sw_rxchain_mask=0xf` | no core is left out |
| `R3` | `0:boardflags4=0x008`, `0:sw_rxchain_mask=0x7` | without bit 8 the mask has no effect |
| `R4` | `0:rxchain=0xb` | core 2 is left out, also in the calibrations |
| `R8` | `0:boardflags4=0x008`, `0:rxchain=0xb` | `rxchain` works without bit 8 |
| `R9` | no `0:sw_rxchain_mask` key | a missing key acts as mask 0 |
| `R6`, `R7`, `R11`, `R12` | `0:sw_txchain_mask` = 0xf, 0x7, 0x0, 0x3 | TX mask effects |
| `R10` | no `0:sw_txchain_mask` key | TX mask effects |
| `G1` | `0:rxgains2gtrisoa0..3` = 1, 4, 10, 15 | `trisoa` on 2.4 GHz |
| `G2` | `0:rxgains2gtrisoa0..3` = 0, 2, 3, 5 | `trisoa` on 2.4 GHz |
| `G3` | `0:rxgains2gtrisoa0..3` = 6, 8, 9, 11 | `trisoa` on 2.4 GHz |
| `G4` | `0:rxgains2gtrisoa0..2` = 12, 13, 14 (core 3 stays 7) | `trisoa` on 2.4 GHz |

What we read from these runs (b43-next work):

- `boardflags4` bit 8: the RX core mask is `rxchain` AND `sw_rxchain_mask`.
  The AND is an inference: no run had both masks other than 0xf and 0xb.
  Without bit 8, `sw_rxchain_mask` and `sw_txchain_mask` have no effect. A
  core outside the mask is skipped in several core loops, and the RX core
  register PHY 0x0160 gets 0x80 | mask (calibrations still open all cores of
  `rxchain`).
- With bit 8, PHY 0x10f7 bits 7:6 = (number of bits in
  `sw_txchain_mask`) - 1. Mask 0 or no key counts as 4 chains.
- `rxgains2gtrisoa` sets PHY 0x06f9/0x08f9/0x0af9/0x0cf9 bits 13:9 to
  `trisoa` + 4 on each core, for all 16 values.

`R9`: the second `up` stayed at 40 MHz, so it has one 20 MHz `up` less.
`R8` has one ucode upload more than the others (14 gap records).

## Not here

Other 2.4 GHz runs of the same method stay local because of their size:
A1-A6, A8, A9, A9b, A13, A14 and P0-P7 (PA and power detector keys, for the
TX power table work), and S24H0, S24G1-S24G5 (groups of keys set to the
AP-344's values). The results above do not use them.

## Values set to 0

As `../../README.md` says, with the same tools in the same order
(`mask2.py`, `scrub.py`, `ccscrub.py`, then the 2-byte step for SHM reads).
`verify.py` is clean on every file. The counts per run are in
`masked.tsv`.
