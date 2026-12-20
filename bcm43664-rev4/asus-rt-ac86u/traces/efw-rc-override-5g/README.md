# ASUS RT-AC86U: `efw-monitor-dbg` traces of the BCM43664 firmware with a read override (5 GHz RC calibration)

Each file is one firmware boot of the 5 GHz radio (`0001:01:00.0`) with a
firmware image where one radio read is changed by a constant K. The goal
was to see the RC filter values for many inputs. Captured on 2026-12-20.
NVRAM: `../../../../bcm43666-rev4/asus-rt-ac86u/nvram/base.txt` in every
run. Device and the values set to 0:
`../../../../bcm43666-rev4/asus-rt-ac86u/README.md`.

## The override

The RC calibration reads the radio registers 0x87e and 0x87f three times
per `up` (select at `d11+3d8`, data at `d11+3da`). Here every 0x87f read
returns the real value + K. So the three differences 0x87f - 0x87e (d1, d2,
d3) all move by K.

- Tracer: module and `patch_fw.py` from pull request
  aleferri/b43-next-trace-tools#5 ("efw-monitor-dbg: override the value of
  chosen loads"), branch `efw-read-override` of
  nemethhh/b43-next-trace-tools, commit `448a096`. It is not merged yet.
  With no override rule the record format is the one of `../efw-5g`.
- Image, one per K, from linux-firmware 10.28.2 (md5
  `e3bb4457082aa54769253e9168db2269`):
  `patch_fw.py brcmfmac4366c-pcie.bin ovr-kK.bin --watch 0x18400000:19
  --watch 0x18100000:15 --watch 0x18000600:9 --skip-sel 0 --skip-sel 8
  --records 16384 --block 0x400000
  --override addr=d11+0x3da,sel=d11+0x3d8,selmask=0xffff,selval=0x87f,add=K,bits=16`
- The ring moves to `0x312180`. Module: `insmod efw_monitor_dbg.ko
  ring=0x312180 d11=0x18001000 pci=0001:01:00.0`.
- After each changed read the module prints
  `# override: rule 0, d11+3da real X, given Y`. The access line before it
  has the value the firmware got (Y). These lines are kept. The step log
  ends with `override N loads given another value` (N counts all matched
  reads, also at K=0).

## Runs

| run | K | steps after the boot | override lines |
|---|---|---|---|
| `k0-5` | 0 | AP 2 dBm: 36 at 20, 40 (36+) and 80 MHz | 21 |
| `k8-5` | +8 | as `k0-5` | 21 |
| `k16-5`, `k-16-5` | +16, -16 | AP 2 dBm: 36, 44, 48 at 20 MHz; 36+, 40-, 44+ at 40 MHz; 36, 40, 44, 48 at 80 MHz | 63 |
| `k32-5`, `k-32-5` | +32, -32 | as `k16-5` | 63 |
| `s0c-5` | 0 | station, 4 passive scans, no TX | 15 |
| `s200-5` | +200 | station, 12 passive scans, no TX | 39 |

AP runs: hostapd as in `../efw-nvram-5g` (WPA2, empty accept list, a new
hostapd for each state), only channels 36-48. Scan runs: each scan brings
the radio up, and that `up` runs the RC calibration at 36/20 MHz.
`<run>-steps.log` is the log of the capture script. `head` is the next
`seq` at each step. Times after `==` are the PC's; the times on the `head`
lines are the router's clock, which was wrong. No run dropped a record.

What we read from the whole sweep (b43-next work): each RC field (RAD 0xe2,
0xe3, 0xe7, 0xec, 0xed) is a function of d2 alone within a bandwidth, and
RAD 0x37 of d1 alone. At the same d2 the 2.4 GHz and 5 GHz radios give the
same fields. The firmware started at every K that was tried (-176 to +200).
Once, at K=-120, the router reset during the firmware boot; the repeat ran
normally.

## Not here

The sweep has more runs. They stay local because of their size: 5 GHz
passive scans at K = -160 to +192 in steps of 8, without 0 (44 runs, about
22 MB each compressed), three K=0 test runs (`s0-5`, `s0b-5`, `d100-5`),
and `k48-5`, which was stopped after its 20 MHz states. All 40 and 80 MHz
points of this radio are here. At 20 MHz the ends of the range are here and
in `../../../../bcm43666-rev4/asus-rt-ac86u/traces/efw-rc-override-2g`, but
not every step.

## Values set to 0

As the board README says, with the same tools in the same order
(`mask2.py`, `scrub.py`, `ccscrub.py`, then the 2-byte step for SHM reads).
The `# override` lines are not changed. `verify.py` is clean on every file.
The counts per run are in `masked.tsv`.
