# TP-Link Archer A20 v1: `efw-monitor-dbg` trace of the BCM43666 firmware on 5 GHz

`ap-5g.txt.gz` has the accesses the chip's own ARM makes to the watched
windows of radio 0 (`0000:01:00.0`), from the firmware's boot through AP
`up`s on channels 36, 48, 149, 153, 157 and 161 at 20 MHz, 40 MHz and
80 MHz. Captured on 2027-01-02 with the router's own firmware and the A20
EFM3 relayout tracer of aleferri/b43-next-trace-tools#8 (commit `04be23a`).
Device, firmware, method and the values set to 0: `../../README.md`.

- 5,452,086 records, `seq` 0 to 0x533153, and 30 gap records.
- 30 gaps are the 15 uploads of the two ucodes, skipped with
  `--skip-sel 0 --skip-sel 8`: 10902 words of the PSM's and 2448 of the
  PSM-X's each time, the ucode 1128.17405. This is one upload at the
  firmware boot and one in each of the 14 AP states: 200250 skipped
  records. There are no drop gaps and no dropped records.
- The tracer reported `dropped 0`, `waits 34615, the longest 13265593
  polls`, `override 0` and `txd lost 0` at the end of the AP states. The
  full-ring wait bound was `p_block=0x10000000`; waits are not drops.
- 5,390,009 records are in the d11 window and 62,077 in the other watched
  windows: 62,077 in the core wrapper window, none in the VASIP or PMU
  window. Most core wrapper records are at `0x18101408` (60,344); next are
  `0x18101800` (426), `0x18101804` (310), `0x18102804` (295), `0x18102800`
  (236), `0x18102408` (236), `0x18106408` (73), `0x18106800` (73) and
  `0x18101500` (52).
- There are no lines with value `--------` (the accesses whose register
  the tracer does not record), no `# override` lines and no
  `# ring restarted` line. `seq` starts at 0, at the first access after
  firmware download.
- The AP ran with `wl ap 1` and `country` setup, then for each state
  `down`, `chanspec`, `up`, `ssid`, `bss up`, a 20 s settle, and `chanspec`
  and `bss` queries. All 14 states reached `bss up`; the radio was left
  down. Only channels 36 to 48 and 149 to 161 were used, no DFS. No
  station joined and no traffic was sent.

## What is where

`ap-5g-steps.log` is the step log. Its `seq` values are the ring head when
each command ran (decimal). The live log has no wall-clock timestamps and
no per-step head snapshots; the step log records the command `seq` markers,
the command outputs, the cumulative `dropped`/`waits` lines after each
`bss up`, and the final status. The SSID and country command values are
replaced by `<ssid>` and `<country>`.

| chanspec | `up` `seq` | dropped records | waits |
|---|---|---|---:|
| 36/20 (0xd024) | 0x4cc | 0 | 1712 |
| 48/20 (0xd030) | 0x312a6 | 0 | 3777 |
| 36/40 (0xd826) | 0x64c6d | 0 | 5888 |
| 36/80 (0xe02a) | 0x9dfc7 | 0 | 9293 |
| 149/20 (0xd095) | 0xe8b7d | 0 | 11339 |
| 153/20 (0xd099) | 0x129977 | 0 | 13346 |
| 157/20 (0xd09d) | 0x15e153 | 0 | 15374 |
| 161/20 (0xd0a1) | 0x1b3df2 | 0 | 17428 |
| 149/40 (0xd897) | 0x1f3ddd | 0 | 19511 |
| 157/40 (0xd89f) | 0x232e1c | 0 | 21602 |
| 149/80 (0xe09b) | 0x296245 | 0 | 24859 |
| 153/80 (0xe19b) | 0x328de4 | 0 | 28118 |
| 157/80 (0xe29b) | 0x3b55a5 | 0 | 31361 |
| 161/80 (0xe39b) | 0x454217 | 0 | 34615 |

The waits column is cumulative. Every state also has its two upload gaps
(10902 + 2448 skipped, 13350 per state), for 30 upload gaps and 200250
skipped records in total; the initial boot section has its own two upload
gaps. There are no drop gaps.

| `seq` | step |
|---|---|
| 0x0 | firmware boot and `dhd` module init |
| 0x4cc | `wl status`, `down`, `ap 1`, `country` setup; first `up` (36/20) |
| 0x532803 | final `down`; radio left down |

The trace ends at `seq` 0x533153; the final status read saw head and tail at
5452116 (0x533154).

`b43trace split-trace --on chanspec` cuts it into `00-init-parziale` and 14
segments, 15 segment files from 14 chanspec boundaries. The returned names
are `01-up-ch36-bw20`, `02-up-ch48-bw20`, `03-up-ch36-bw40`,
`04-up-ch36-bw80`, `05-up-ch149-bw20`, `06-up-ch153-bw20`,
`07-up-ch157-bw20`, `08-up-ch161-bw20`, `09-up-ch149-bw40` and
`10-up-ch157-bw40`, then `11-up-ch149-bw80.txt` through
`14-up-ch149-bw80.txt`. The last four have the same channel label in the
file name (an upstream `split-trace` limitation: the segments, in order
149/80, 153/80, 157/80 and 161/80, have no inner chanspec the splitter can
label from); their numeric prefixes `11` to `14` follow the AP state order.

## Values set to 0

As `../../README.md` says, plus these counts:

- AMT data: 580 values on 580 lines (416 reads, 164 writes); 7484 other AMT
  lines are unchanged. Key table data: 0 values changed; 1024 key-table
  lines were already zero.
- Template RAM data with a part of a router MAC address: 5922 values. SHM
  data with a part of a router MAC address: 55 values. MAC write lines and
  values: 5977.
- SSID occurrences: 7174 in total (4296 in template RAM writes, 2878 in SHM
  writes), on 7300 lines. The template byte offsets are 24 bytes across
  three copies (`0x232`-`0x239`, `0x4b2`-`0x4b9`, `0x726`-`0x72d`); the SHM
  offset is 8 bytes (`0x160`-`0x167`).
- The firmware's default `BRCM_TEST_SSID` was protected and left unchanged:
  56 occurrences on 224 lines.
- The country code of the Country element: 2904 occurrences in template RAM
  writes, on 2190 lines. The template byte offsets are 9 bytes across three
  copies (`0x24c`-`0x24e`, `0x4cc`-`0x4ce`, `0x73a`-`0x73c`). There is no
  Country element in the SHM writes.
- Register and SHM read values masked because of a 2-byte MAC match: 21
  values on 21 lines, 19 reads of `d11+180` (`R4`, object select 1) and 2
  reads of `d11+3fe` (`R2`, object select 1).

In all, 16068 lines were changed.
