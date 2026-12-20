# ASUS RT-AC86U: `efw-monitor-dbg` traces of the BCM43666 firmware with a read override (2.4 GHz RC calibration)

Each file is one firmware boot of the 2.4 GHz radio (`0000:01:00.0`) with a
firmware image where every read of radio register 0x87f returns the real
value + K. Captured on 2026-12-20. NVRAM: `../../nvram/base.txt` in every
run. Device and the values set to 0: `../../README.md`.

Tracer: aleferri/b43-next-trace-tools#5 (branch `efw-read-override` of
nemethhh/b43-next-trace-tools, commit `448a096`, not merged yet). The
override, the `patch_fw.py` options, the ring (`0x312180`) and the
`# override` lines are described in
`../../../../bcm43664-rev4/asus-rt-ac86u/traces/efw-rc-override-5g/README.md`.
Here the module had `pci=0000:01:00.0`.

## Runs

| run | K | steps after the boot | override lines |
|---|---|---|---|
| `k0-24` | 0 | AP 2 dBm: channel 1 `[SHORT-GI-20]`, then 1 `[HT40+][SHORT-GI-20]` | 15 |
| `a-80-24` ... `a72-24` | -80, -64, -48, -32, -16, 0, 16, 32, 48, 64, 72 | AP 0 dBm: 1 `[HT40+][SHORT-GI-20]`, then 11 `[HT40-][SHORT-GI-20]`, each stopped right after the start | 15 |
| `s-176-24`, `s176-24` | -176, +176 | station, 12 passive scans, no TX | 39 |

The run name has K, for example `a-16-24` is K=-16. AP runs: hostapd as in
`../efw-nvram-2g` (WPA2, empty accept list, a new hostapd for each state),
`hw_mode g`. In the `a` runs `iw` shows 20 MHz on channel 1 and 40 MHz on
channel 11 (step log). `<run>-steps.log` is the log of the capture script.
`head` is the next `seq` at each step. Times after `==` (scan runs) or before
`stopped` are the PC's; the times on the `head` lines are the router's
clock, which was wrong. No run dropped a record.

What these runs add to the 5 GHz set: the 40 MHz points from the `a` runs,
and the ends of the 20 MHz range from the two scans. At 20 MHz the 2.4 GHz
RAD 0x37 follows another rule than at 5 GHz.

## Sweep 2: K = ±96 to ±160 (`a` runs)

Captured on 2026-12-20, 11:43 to 11:57 (PC time), with the same safety
steps as the 5 GHz sweep 2 (timeline and the internet-check stops are in
`../../../../bcm43664-rev4/asus-rt-ac86u/traces/efw-rc-override-5g/README.md`).
Each run: firmware boot, `iw` TX power 2 dBm, then fixed 0 mBm (`iw` shows
0.00 dBm), then 2 AP starts at 0 dBm, `hw_mode g`, each stopped right after
`AP-ENABLED`: channel 1 `[HT40+]` (`iw` shows 20 MHz, center 2412 MHz) and
channel 11 `[HT40-]` (40 MHz, center 2452 MHz). hostapd as in the 5 GHz
sweep 2. Every run has 15 `# override` lines, and in every line
given - real = K. "d2 seen" is 0x87f (given) - 0x87e per calibration.

| run | K | d2 seen | what it supports (b43-next work) |
|---|---|---|---|
| `a-160-24` | -160 | 381-389 | 20 and 40 MHz rule check |
| `a-144-24` | -144 | 395-405 | 20 and 40 MHz rule check; 40 MHz band check |
| `a-128-24` | -128 | 414-419 | as `a-144-24` |
| `a-112-24` | -112 | 430-437 | as `a-144-24` |
| `a-96-24` | -96 | 446-450 | as `a-144-24` |
| `a96-24` | +96 | 637-643 | as `a-144-24` |
| `a112-24` | +112 | 653-662 | 20 and 40 MHz rule check |
| `a128-24` | +128 | 670-677 | 20 and 40 MHz rule check |
| `a144-24` | +144 | 686-693 | 20 and 40 MHz rule check |
| `a160-24` | +160 | 701-707 | 20 and 40 MHz rule check; at 20 MHz, d2 704 gives RAD 0xed [5:0] = 37 |

Band check (b43-next analysis): at 40 MHz, 25 d2 values in 395-637 were
seen from both radios, with no difference in any field. The 2.4 GHz RAD
0x37 at 20 MHz follows its own rule in these runs too.

## Not here

They stay local because of their size or because they add nothing new.
First sweep: passive scans at K = -160 to +160 in steps of 16, K=0
included (21 runs, about 16 MB each compressed), the `a` runs at K = -72,
-56, -40, -24, -8, 8, 24, 40, 56 (9 runs, about 2.4 MB each), and
`a0p-24`, a K=0 test of the power setting. Sweep 2: `a176-24-fail3`, the
K=+176 run that the internet check stopped in the firmware boot step. It
has only the calibration of the first `up`, before any AP start. No AP run
at K = -176 or +176 was made on this radio.

## Values set to 0

As `../../README.md` says, with the same tools in the same order
(`mask2.py`, `scrub.py`, `ccscrub.py`, then the 2-byte step for SHM reads).
The `# override` lines are not changed. `verify.py` is clean on every file.
The counts per run are in `masked.tsv`.
