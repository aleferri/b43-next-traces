# HP 2230 (BCM43142): read perturbation maps

Made with `pmap/pmap.py` of aleferri/b43-tools (branch `vchip`) from this board's `mmio-attach` capture; `pmap/README.md` there
describes the files. Each directory is one sweep. All four share the same baseline: `reads.tsv` is identical and `baseline.json`
differs only in its `noise` list.

| directory | perturbed reads | rows | `noise` |
|---|---|---|---|
| `srom-phy-radio` | SROM (mmio16 0x8c4-0xa0a), mmio32 0x600, 0x3600, 0x3664, PHY, radio | 576 | MMIO 0x208, 0x248, 0x288, 0x2c8 |
| `srom` | SROM | 140 | MMIO 0x224, 0x228 |
| `phy-radio-diffs` | PHY, radio | 652 | none |
| `srom-diffs` | SROM, 18 of the words | 72 | none |

The `-diffs` maps were made with `--diffs`: each change in `map.jsonl` also lists its differing values as `[index, base, run]`.

The mmio16 inputs 0x8c4-0xa0a are SROM words: the word at `../srom.txt` offset (address - 0x840) is the baseline value of each.
