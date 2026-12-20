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

## Sweep 2: 40 and 80 MHz (`a` runs)

Same image build (other K) and module as above. Captured on 2026-12-20,
10:51 to 11:38 (PC time). Each run: firmware boot, `iw` TX power 2 dBm,
then fixed 0 mBm (`iw` shows 0.00 dBm), then 4 AP starts at 0 dBm. Each AP
was stopped right after `AP-ENABLED`. Channels and widths as `iw` shows
them:

- channel 36 `[HT40+]`: 40 MHz, center 5190 MHz
- channel 44 `[HT40+]`: 40 MHz, center 5230 MHz
- channel 36, VHT80: 80 MHz, center 5210 MHz (seg0 42)
- channel 44, VHT80: 80 MHz, center 5210 MHz (seg0 42)

hostapd: WPA2-PSK with a random passphrase, empty accept list
(`macaddr_acl=1`), `noscan=1`, `hw_mode a`, a new hostapd for each start,
stopped by a 15 s timeout at the latest. Every run has 27 `# override`
lines (3 per calibration). In every line, given - real = K. "d2 seen" is
0x87f (given) - 0x87e per calibration, read from the trace.

| run | K | d2 seen | what it supports (b43-next work) |
|---|---|---|---|
| `a0-5` | 0 | 519-527 | K=0 control |
| `a-48-5` | -48 | 474-478 | 40/80 MHz rule tables |
| `a48-5` | +48 | 568-572 | 40/80 MHz rule tables |
| `a-64-5` | -64 | 456-464 | 40/80 MHz rule tables |
| `a64-5` | +64 | 585-588 | 40/80 MHz rule tables |
| `a-80-5` | -80 | 439-445 | 40/80 MHz rule tables |
| `a80-5` | +80 | 600-606 | 40/80 MHz rule tables |
| `a-96-5` | -96 | 423-430 | 40/80 MHz rule tables |
| `a96-5` | +96 | 616-621 | 40/80 MHz rule tables |
| `a-112-5` | -112 | 409-413 | 40/80 MHz rule tables |
| `a112-5` | +112 | 630-637 | 40/80 MHz rule tables |
| `a-128-5` | -128 | 390-400 | 40/80 MHz rule tables |
| `a128-5` | +128 | 648-652 | 40/80 MHz rule tables |
| `a-144-5` | -144 | 376-382 | 40/80 MHz rule tables; at 20 MHz, d2 382 gives RAD 0xe7 field 118 again |
| `a144-5` | +144 | 661-669 | 40/80 MHz rule tables |
| `a-160-5` | -160 | 360-364 | low end of the 40 and 80 MHz range |
| `a160-5` | +160 | 680-685 | 40/80 MHz rule tables; RAD 0xe2 [6:0] at 40 MHz stays at 127 |
| `a176-5` | +176 | 696-703 | as `a160-5` |
| `a192-5` | +192 | 712-718 | as `a160-5` |
| `a200f-5` | +200 | 720-728 | as `a160-5`; high end of the range |

From the b43-next analysis of both sweeps: the 40 MHz calibrations reach
d2 360-723 and the 80 MHz ones d2 361-728. At 80 MHz the firmware writes
no RAD 0xec or 0xed. RAD 0xe2 [6:0] at 40 MHz stays at 127 for d2 675-723.
The 6-bit fields of RAD 0xec and 0xed go above 31 with no wrap.

### Timeline and stops

The PC checked its internet connection before each run and every 10 s
during it. On a failed check it killed the run, stopped hostapd and unbound
both radios. A second check 2 minutes later was OK each time. This happened
three times in sweep 2. The cause is not known.

- 11:03, in the firmware boot step of the first K=+80 run, before any AP
  start. That partial run is not here. `a80-5` is the repeat (11:06).
- 11:37, in the K=+200 run, 5-10 s after its 4th AP had stopped. The trace
  `a200f-5` has all 4 starts and all 27 `# override` lines. Its step log
  ends before the status step, but its gap lines show 0 dropped records.
- 11:57, in the firmware boot step of the 2.4 GHz K=+176 run (see
  `../../../../bcm43666-rev4/asus-rt-ac86u/traces/efw-rc-override-2g`).
  No radio run was made after this.

Run order: `a0-5`, `a48-5`, `a-48-5`, `a64-5`, `a-64-5`, first stop, then
`a80-5`, `a-80-5`, and so on up to `a160-5`, `a-160-5`, then `a176-5`,
`a192-5`, `a200f-5`, second stop.

## Not here

The sweeps have more runs. They stay local because of their size or
because they add nothing new. First sweep: 5 GHz passive scans at
K = -160 to +192 in steps of 8, without 0 (44 runs, about 22 MB each
compressed), three K=0 test runs (`s0-5`, `s0b-5`, `d100-5`), and `k48-5`,
which was stopped after its 20 MHz states. Sweep 2: `a80-5-fail1`, the
partial K=+80 run above. It has only the calibration of the first `up`,
before any AP start, and `a80-5` also has that one. All 40 and 80 MHz AP runs of both sweeps are here.
At 20 MHz the ends of the range are here and in
`../../../../bcm43666-rev4/asus-rt-ac86u/traces/efw-rc-override-2g`, but
not every step.

## Values set to 0

As the board README says, with the same tools in the same order
(`mask2.py`, `scrub.py`, `ccscrub.py`, then the 2-byte step for SHM reads).
The `# override` lines are not changed. `verify.py` is clean on every file.
The counts per run are in `masked.tsv`.
