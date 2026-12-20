# ASUS RT-AC86U: `efw-monitor-dbg` traces of the BCM43664 firmware with NVRAM variants (5 GHz)

Each file is one firmware boot of the 5 GHz radio (`0001:01:00.0`) with one
board NVRAM variant. The goal was to see which NVRAM keys change which
register writes. Captured on 2026-12-19 and 2026-12-20.

Device, firmware, patched image and the values set to 0:
`../../../../bcm43666-rev4/asus-rt-ac86u/README.md`. Firmware, patch
options, module and ring (`0x311f20`) are the same as for `../efw-5g`.

## Steps

AP runs (all names without `scan-`):

1. The variant is copied over the board NVRAM file
   (`brcmfmac4366c-pcie.asus,rt-ac86u.txt`), then the PCI device is bound to
   `brcmfmac` (firmware boot).
2. The phy goes into its own network namespace. `txpower fixed 200` (2 dBm).
3. hostapd on 36 `[SHORT-GI-20]` (chanspec 0xd024), on 36
   `[HT40+][SHORT-GI-20][SHORT-GI-40]` (0xd826), and on 36 with 802.11ac at
   80 MHz (0xe02a).
4. hostapd stops, the device is unbound.

hostapd: `hw_mode a`, WPA2, an empty accept list, `noscan`.

Scan runs (`scan-*`): the same boot, then a station interface and two
passive scans (`iw ... scan passive`), with no TX. The scan visits 36-64,
100-116 and 132-140. The number after each scan in the step log is the
number of BSSs found.

The 2.4 GHz radio was unbound during all runs. `<run>-steps.log` is the log
of the capture script. `head` is the next `seq` at the start of each step.
The time is the router's clock, which was wrong. No run dropped a record.
The gap records are the ucode uploads, skipped as in `../efw-5g`. A
`# ring restarted` line means that the firmware was loaded again, and `seq`
starts at 0 again after it. In `R0a` and `scan-E5c` this happens early in
the first boot.

## Runs

NVRAM: `../../../../bcm43666-rev4/asus-rt-ac86u/nvram/base.txt` and, per
run, the keys in `variants.txt` there (scan runs: the name without `scan-`).
Base values for the 5 GHz radio: `rxgains5g*trisoa` 6, `elnagain` 3,
`trelnabyp` 1 on all cores and in all sets (5g, 5gm, 5gh),
`1:boardflags4=0x8`.

| run | change from base | used for |
|---|---|---|
| `B0`, `R0a`, `Q6` | none | control. PHY 0x1144-0x1147 differ between them |
| `R5` | `1:boardflags4=0x108` | bit 8 on this radio: it has no `sw_rxchain_mask` key, so the mask is 0 |
| `Q0`, `Q15` | `1:rxgains5gtrisoa*` and `1:rxgains5ghtrisoa*` = 0 or 15 on all cores | AGC values follow `trisoa`; all cores equal |
| `T0` | `1:rxgains5gtrisoa0..3` = 0, 1, 2, 3 | AGC tables per core, `trisoa` 0-15 |
| `T1` | = 4, 5, (6), 7 | as `T0` |
| `T2` | = 8, 9, 10, 11 | as `T0` |
| `T3` | = 12, 13, 14, 15 | as `T0` |
| `E1` | `1:rxgains5gelnagaina0..3` = 0, 1, 5, 7 | AGC with other `elnagain` |
| `F1` | `1:rxgains5gelnagaina0..2` = 2, 4, 6 | AGC with other `elnagain` |
| `E2` | `1:rxgains5gtrelnabypa0` and `2` = 0 | `trelnabyp` 0 |
| `Y1`-`Y4` | `1:rxgains5gtrelnabypa*` = 0 on all cores; `trisoa` 0-3, 4-7 (core 2 stays 6), 8-11, 12-15 | AGC tables with `trelnabyp` 0 |
| `S5H0` | the 5 GHz keys of the AP-344 | start of the RAD 0xb6 bisection |
| `S5G4` | AP-344 values of `aga*`, `agbg*`, `rxgainerr5ga*`, `rxgains5g*trisoa*` | RAD 0xb6 bisection |
| `S5G4a` | only `rxgains5g*trisoa*` = 5 | RAD 0xb6 follows `trisoa` |
| `S5G4b` | only `rxgainerr5ga*` | RAD 0xb6 bisection |
| `S5G4c` | only `aga*`, `agbg*` | RAD 0xb6 bisection |
| `scan-B0` | none | scan control |
| `scan-B13` | 5g `trisoa` 2, 5gm 9, 5gh 13 | which set each channel uses |
| `scan-E5c` | 5g `trisoa` 2, 3, 4, 5; 5gm 9, 10, 11, 12 | fallback control |
| `scan-E5a` | as `E5c`, all `1:rxgains5gh*` keys removed | 5gh missing |
| `scan-E5b` | as `E5c`, 5gh erased (7, 15, 1) on all cores | 5gh erased |
| `scan-E5d` | as `E5c`, 5gh erased on cores 0 and 2, 5gm `elnagain` 1 | per-core fallback |
| `scan-E5e` | as `E5b`, 5gm erased too | 5gh and 5gm erased |

What we read from these runs (b43-next work):

- PHY 0x06f9 (per core) bits 13:9 = `trisoa` + 4. Below channel 100 the key
  is `rxgains5g*`. From channel 100 it is `rxgains5gh*`; if the core's 5gh
  entry is erased (7, 15, 1) or missing, `rxgains5gm*`; if that is erased
  too, `rxgains5g*`.
- 0x06e2/0x06e4 (fields at bits 3:1 and 9:7) follow `trisoa` - `elnagain`,
  per core. RAD 0xb6 and 0x06ee bit 2 follow `trisoa`, `elnagain`,
  `trelnabyp` and the bandwidth; we found no closed rule, only tables.
- At 20 MHz the scans give the same AGC values on every channel 36-64 and
  100-140, for the same keys.
- PHY 0x1144-0x1147 and 0x1244-0x1247 change between runs with the same
  NVRAM (`B0`, `R0a`, `Q6`), so they are not board data.

## Not here

Other 5 GHz runs of the same method stay local because of their size:
B1-B7, B11, B12 (PA, power detector and `boardflags4` keys, for other work),
S5G1-S5G3, S5G5 (other AP-344 key groups), Q1-Q5 and Q7-Q14 (each T run
gives the same per-core values as the Q run with that `trisoa`), B0r (a
repeat of B0), and the scans scan-B9 (`1:ccode=CN`) and scanus-B0.

## Values set to 0

As the board README says, with the same tools in the same order
(`mask2.py`, `scrub.py`, `ccscrub.py`, then the 2-byte step for SHM reads).
`verify.py` is clean on every file. The counts per run are in
`masked.tsv`.
