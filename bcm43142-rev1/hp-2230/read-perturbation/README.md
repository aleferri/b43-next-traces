# HP 2230 (BCM43142): read perturbation maps

Made with `pmap/pmap.py` of aleferri/b43-tools (branch `vchip`) from this board's `mmio-attach` capture; `pmap/README.md` there
describes the files. Each directory is one sweep. All of them share the same baseline: `reads.tsv` is identical and `baseline.json`
differs only in its `noise` list.

| directory | perturbed reads | rows | `noise` |
|---|---|---|---|
| `srom-phy-radio` | SROM (mmio16 0x8c4-0xa0a), mmio32 0x600, 0x3600, 0x3664, PHY, radio | 576 | MMIO 0x208, 0x248, 0x288, 0x2c8 |
| `phy-radio-diffs` | PHY, radio | 652 | none |
| `srom-diffs` | SROM, 18 of the words | 72 | none |
| `phy-rewrites` | the PHY's read-modify-writes that change no bit, pmap's 4 values | 188 | MMIO 0x224, 0x228 |
| `phy-rewrites-sets` | the same, the bits those values left untried | 42 | MMIO 0x224, 0x228 |
| `radio-rewrites` | the 2065's read-modify-writes that change no bit, pmap's 4 values | 124 | MMIO 0x224, 0x228 |
| `radio-rewrites-sets` | the same, each read flipped whole, by 0x5555 and by 0xaaaa | 93 | none |
| `saved-reads-sets` | the reads wl makes before a read-modify-write of the same register | 36 | none |
| `followup-sets` | 0x86d, 0x4eb and 0x4d7 in the PAPD round, 0x682 after it, 0x4a4 in the periodic calibration, cckPwrOffset | 45 | none |
| `papd-682-sets` | 0x682 before its last write in the PAPD calibration, bits 1-8 from 100 to 255 | 19 | none |

The `-diffs` maps were made with `--diffs`: each change in `map.jsonl` also lists its differing values as `[index, base, run]`.

The other seven were made with `--diffs` too, from the reads or the values in their `inputs.reads` or `inputs.sets`:
`--reads inputs.reads --per-read 999`, which leaves the two reads in polls of `phy-rewrites` as captured (`followup-sets`
changes them), or `--sets inputs.sets`. The `phy_lcn40.c:LINE` in their comments are lines of aleferri/b43-next's
`lcn40-support` at 8fddaed. `papd-682-sets` is two sweeps against the same baseline, and its `outputs.tsv` is pmap's of
both. In the maps without them in `noise`, MMIO 0x208, 0x248, 0x288 and 0x2c8 change between two values in some runs: the DMA
rings' addresses.

The mmio16 inputs 0x8c4-0xa0a are SROM words: the word at `../srom.txt` offset (address - 0x840) is the baseline value of each.
