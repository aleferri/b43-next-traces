# Askey RTV1907 (Fastweb FASTGate): `efw-monitor-dbg` trace of the BCM43664 firmware over a set of chanspecs

Accesses of the chip's own ARM to the d11 register window while
`capture_efw_ap.sh` (b43-next-trace-tools, branch `tracer-v2`) brings the
radio up as an AP and walks chanspecs, in the format of `../efw-full`, with
the same gap records for the ucode uploads (10786 words of the PSM's and 2168
of the PSM-X's each time). SHM 0 reads back 0x0468, as there.

One trace, `seq` continuous from 5 to 0x39af6c: no gap record has dropped
records, and there is no `# dropped` or `# ring restarted` line. Records 0 to
4 are not in it: it starts at the first gap record.

## Segments

One file per cycle, cut at the first `W4 d11+120 00000400` after the previous
cycle's chanspec write: the head of the ucode reload, which comes before the
chanspec into SHM 0x00a0. `zcat` in name order gives the whole trace back.

- `00` also has the firmware's boot: two uploads before its chanspec, one in
  every other segment.
- `17` runs to the end of the trace.
- The lines with value `--------` are all `STRH` to `d11+54a` (pc 0x24330e),
  9 per segment.

The names have the low channel of the block, as `b43trace split-trace` does;
the chanspec has the center one.

| file | `seq` | chanspec | written at |
|---|---|---|---|
| `00-ch36-bw20` | 0x5 - 0x30156 | 0xd024 | 0x1317 |
| `01-ch40-bw20` | 0x30157 - 0x5c1ee | 0xd028 | 0x311d9 |
| `02-ch44-bw20` | 0x5c1ef - 0x84bdf | 0xd02c | 0x5d271 |
| `03-ch36-bw40` | 0x84be0 - 0xb03d5 | 0xd826 | 0x85c62 |
| `04-ch44-bw40` | 0xb03d6 - 0xdc89e | 0xd82e | 0xb1458 |
| `05-ch149-bw40` | 0xdc89f - 0x10381e | 0xd897 | 0xdd921 |
| `06-ch157-bw40` | 0x10381f - 0x1369a6 | 0xd89f | 0x1048a1 |
| `07-ch36-bw80` | 0x1369a7 - 0x16ddd8 | 0xe02a | 0x137a27 |
| `08-ch149-bw80` | 0x16ddd9 - 0x1a7d55 | 0xe09b | 0x16ee5b |
| `09-ch52-bw80` | 0x1a7d56 - 0x1fae66 | 0xe03a | 0x1a8df6 |
| `10-ch100-bw80` | 0x1fae67 - 0x25421d | 0xe06a | 0x1fbf07 |
| `11-ch132-bw80` | 0x25421e - 0x2b0f1d | 0xe08a | 0x2552be |
| `12-ch36-bw20` | 0x2b0f1e - 0x2d93ae | 0xd024 | 0x2b1fa0 |
| `13-ch40-bw20` | 0x2d93af - 0x305926 | 0xd028 | 0x2da431 |
| `14-ch44-bw20` | 0x305927 - 0x32f785 | 0xd02c | 0x3069a9 |
| `15-ch48-bw20` | 0x32f786 - 0x359ffc | 0xd030 | 0x330808 |
| `16-ch144-bw20` | 0x359ffd - 0x37842b | 0xd090 | 0x35b09d |
| `17-ch149-bw20` | 0x37842c - 0x39af6c | 0xd095 | 0x3794ae |
