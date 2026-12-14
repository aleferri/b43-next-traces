# Askey RTV1907 (Fastweb FASTGate): `efw-monitor-dbg` trace of the BCM43664 firmware, boot to scan

`full.txt.gz` has the accesses the chip's own ARM makes to the d11 register
window from the firmware's boot through its first `up`, a scan of the 5 GHz
channels and the return to channel 36, as `efw-monitor-dbg` with gap records
(b43-next-trace-tools, ring magic `EFM2`) serves them. The device, driver and
firmware are those of `../efw-init`. Only the d11 window was watched.

- 1056010 records, `seq` 0 to 0x101d0f, and six gap records: no record
  dropped. The gaps are the three uploads of the two ucodes, skipped with
  `--skip-sel 0 --skip-sel 8`: 10786 words of the PSM's and 2168 of the
  PSM-X's each time, the ucode 1128.13905 (SHM 0 and 2 read back 0x0468 and
  0x3651), whose words `b67-fwcutter.py` takes from `rtecdc.bin`.
- 36 lines with value `--------`, the accesses whose register the tracer does
  not record: 18 `STRH` to `d11+54a` and 18 `LDR` from `d11+178`.

## What is where

| `seq` | |
|---|---|
| 0x0003 | first upload of the ucodes |
| 0x04f0 | second upload: the attach |
| 0x1316 | the attach's chanspec, 0xd024 (36/20), into SHM 0x00a0 |
| 0x17497 | third upload: the `up` |
| 0x18425 | the `up`'s chanspec, 36/20 |
| 0x26519 - 0xcf6a8 | 24 more chanspecs, about 0x7500 records apart: 40-48, 149-165, 52-64, 100-144, all at 20 MHz |
| 0xd6c38 | 36/20 again, to the end |

During the scan MACCONTROL has INFRA and BEACPROMISC set and the MAC is
disabled and enabled at each channel. Two neighbouring channels' cycles
differ in about 45 writes of some 30000.

## Use

```sh
b43trace mmio2ops full.txt -o full.ops          # the op classes of test/integration
b43trace split-trace --on chanspec full.ops seg/  # a segment per chanspec write
```

`mmio2ops` reads the format as `efw`: the `seq` is the ts column and a gap
record is a `MARK`. Cut on the chanspec, `00-init-parziale` ends at the
attach's chanspec and `01-up-ch36-bw20` runs from there through the third
upload, a `MARK` at op 80041, to the `up`'s; then a segment per channel of
the scan, and the last one is channel 36 to the end.
