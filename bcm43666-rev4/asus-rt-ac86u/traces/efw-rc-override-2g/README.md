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

## Not here

They stay local because of their size: passive scans at K = -160 to +160
in steps of 16, K=0 included (21 runs, about 16 MB each compressed), the `a` runs
at K = -72, -56, -40, -24, -8, 8, 24, 40, 56 (9 runs, about 2.4 MB each), and
`a0p-24`, a K=0 test of the power setting.

## Values set to 0

As `../../README.md` says, with the same tools in the same order
(`mask2.py`, `scrub.py`, `ccscrub.py`, then the 2-byte step for SHM reads).
The `# override` lines are not changed. `verify.py` is clean on every file.
The counts per run are in `masked.tsv`.
