# Aruba AP-344: the TX path of the firmware on 5 GHz, with one station

These files are the TX part of two `efw-monitor-dbg` traces of radio 0
(5 GHz) with the stock firmware 10.28.2, taken on 2026-12-21. An AP of
our own sent TCP and ping traffic to one station (an Intel laptop,
`iwlwifi`). Device and firmware: `../../README.md`.

The tracer is the EFM3 version of b43-next-trace-tools (commit
`36d7d37`, branch `efw-tx-trace`, in the fork nemethhh/b43-next-trace-tools, not yet upstream). Besides
the accesses it writes time records, DMA descriptor records and copies
of the start of each TX frame (`# time`, `# txd`, `# txcopy`,
`# txbytes`, `# hot` lines).

## Image and run

- `patch_fw.py --d11 0x18001000 --watch 0x18400000:19 --watch
  0x18100000:15 --skip-sel 0 --skip-sel 8 --records 16384 --block
  0x400000` and
  - H1: `--clock pmccntr --tick 100000 --txd`
  - H2: the same and `--txd-max 64 --txd-copy 164
    --hot d11+0x12c:count:4096 --hot d11+0x230:count:4096`
- Module loaded with `ring=0x312c40 d11=0x18001000 pci=0000:01:00.0`.
  The phy stayed in the root network namespace.
- `iw reg set RO` before any TX. hostapd: 48/20 and 36/80, 2 dBm, WPA2,
  an accept list with the one station.
- Station traffic, H1: 20 pings, then TCP 10 s down and 10 s up at full
  rate. H2: 60 pings right after the join, then TCP 15 s down and 15 s
  up at 20 Mbit/s.

## Files

| file | case | `seq` (ring head at the case start) |
|---|---|---|
| `tx-h1.txt.gz` | H1: 48/20, then 36/80 twice (the first 36/80 run was disturbed on the station side) | 48/20 0x19645, 36/80 0x1e0906, 36/80 again 0x3320c3 |
| `tx-h2-48-20.txt.gz` | H2 on 48/20, after the firmware boot | 0x19597 |
| `tx-h2-36-80.txt.gz` | H2 on 36/80, same boot | 0x109217 (`seq` goes on from the 48/20 file) |

H1 has no `# txcopy` lines (no `--txd-copy`).

- Kept: all `#` lines, the reads of `d11+170` to `d11+17c` (TX status)
  and the accesses to `d11+180` / `d11+184` (TSF). All other records were
  left out at capture time (not masked); the full traces were not kept.
  `seq` is the ring slot, as in the full trace.
- No record was dropped.
- The tracer writes 0 for every address of the 802.11 header in its frame
  copies (checked: all address fields are 0 in all 30440 copies). The d11
  TX header bytes are as the firmware wrote them. No frame body is copied.

## Use

`b43trace mmio2ops --format efw` of the upstream repo reads the access
lines and skips the EFM3 lines. The tracer commit above also turns them
into MARK lines and has `--txstatus` to decode the TX status reads.
