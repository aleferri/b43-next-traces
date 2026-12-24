# Aruba AP-344: `efw-monitor-dbg` traces of the BCM43465 firmware

The AP-344 is an enterprise access point with two BCM43465 radios on PCIe.
The BCM43465 is a 4366c0 die, like the BCM43664 of `../../bcm43664-rev4`.

## Device

- Host: BCM4908 (arm64), OpenWrt with an AP-344 port, Linux 6.18.67,
  `brcmfmac`.
- Radios: chip id 0xa9c9 (43465), chip rev 4, d11 core rev 65 (0x41),
  AC-PHY rev 33 (0x21), radio 20693. Radio 0 (PCI `0000:01:00.0`) runs on
  5 GHz, radio 1 (`0001:01:00.0`) on 2.4 GHz.
- Firmware: linux-firmware `brcmfmac4366c-pcie.bin` 10.28.2 (r769115),
  md5 `e3bb4457082aa54769253e9168db2269`. Its ucode is 1128.17924: SHM 0
  and 2 read back 0x0468 and 0x4604 after the upload.
- No `wl` tool ran on this board, so there is no `wl-revinfo.txt`.

## Traces

| folder | radio | band | states |
|---|---|---|---|
| `traces/efw-2g` | 1 | 2.4 GHz | 1, 6, 11 at 20 MHz; 1+, 6-, 11- at 40 MHz; two idles of 130 s |
| `traces/efw-5g` | 0 | 5 GHz | 36, 40, 44, 48 at 20 MHz; 36+, 44+ at 40 MHz; 36 at 80 MHz; one idle of 130 s |
| `traces/efw-2g-chans` | 1 | 2.4 GHz | 2 to 10 at 20 MHz; 3+ to 7+, 5-, 10-, 11-, 6- at 40 MHz; TX power steps up to 17 dBm |
| `traces/efw-2g-scan` | 1 | 2.4 GHz | a station: three passive scans of 1 to 11, one of 6 |
| `traces/efw-5g-power` | 0 | 5 GHz | 48/20, 48-/40, 36/80; TX power steps up to 17 dBm |
| `traces/efw-5g-tx` | 0 | 5 GHz | TX records only: 48/20 and 36/80 with one station and traffic |
| `traces/efw-5g-ps` | 0 | 5 GHz | Asus firmware 10.10.122.20, a part of the records: 149/80, one station with power save and scans |
| `traces/efw-5g-sta160` | 0 | 5 GHz | a station: joins to an AP on 44 at 160 MHz, with TX headers |
| `traces/efw-5g-radio1` | 1 | 5 GHz | 36 at 20 MHz, no TX power reading; ChipCommon and GCI too |

All are in the format of `../../bcm43664-rev4/askey-rtv1907/traces/efw-full`:
the lines of `efw-monitor-dbg` (b43-next-trace-tools `f3ed9ba`, ring magic
`EFM2`) as the host module serves them, with gap records.
`efw-5g-tx` and `efw-5g-ps` are from a newer tracer (ring magic `EFM3`)
with time, DMA descriptor and frame copy lines, and keep only a part of
the records. Their READMEs say which. `efw-5g-ps` has another firmware:
the Asus 4366c0 image 10.10.122.20. `efw-5g-sta160` and `efw-5g-radio1`
are from a newer tracer too, with DMA descriptor and frame copy lines.

## Capture method

- The firmware image was patched with
  `patch_fw.py --d11 0x18001000 --watch 0x18400000:19 --watch 0x18100000:15
  --watch 0x18000600:9 --skip-sel 0 --skip-sel 8 --records 16384
  --block 0x400000`.
  The extra windows are the VASIP (512 KiB), the core wrappers (32 KiB)
  and the PMU registers (512 bytes).
- The module was built out of tree against the board's kernel.
- Only the traced radio was changed. Its netifd radio was set down. The
  module was loaded with `pci=` of that radio, `firmware_class` got a path
  with the patched image, and that one PCI device was unbound from
  `brcmfmac` and bound again. The other radio kept the normal image.
- The radio's phy went into its own network namespace. A hostapd of our own
  ran there: WPA2, an empty accept list (no station could join), `noscan`.
  `iw ... set txpower fixed 200` (2 dBm) ran before the first start.
- `efw-2g-scan` ran no hostapd: the phy was a station that only scanned.
- Each state is a new hostapd. A start is two firmware `up`s: one on the
  old chanspec, then one on the new chanspec (one exception, see
  `efw-5g`).
- The trace was read over a wired link to a PC.

## What is not in the files

- The ucode words. The tracer skipped the data port while the object
  select was 0 (PSM) or 8 (PSM-X): 11150 and 2380 words at each upload.
  Each skip is a gap record. This was done at capture time.
- No access to the VASIP window and no access to the PMU window was
  recorded. So there are no VASIP program words.
- Chipcommon was not watched, so there are no SROM or OTP reads
  (`efw-5g-radio1` has it, without its UART data).

## Values set to 0

The trace was read in full first. Then values were changed on the PC, after
the capture. A changed value is written as `00000000`. The line stays, so
`seq`, the object address and its auto-increment stay right.

- AMT (object select 4): all values of the data port, reads and writes.
- Key table (object select 0xc): all values written.
- Template RAM data (`d11+134`) and SHM data (object select 1) where a MAC
  address of the AP is written: each value that holds 2 or more of its
  bytes.
- The SSID: its bytes in the template RAM and SHM writes are 0. The other
  bytes of the same words are kept. The firmware's default `BRCM_TEST_SSID`
  is kept.
- The country code of the Country element (id 7) in the template RAM
  writes: its 2 letters and the environment byte after them are 0. The
  other bytes of the element are kept.
- A few register values matched 2 bytes of a MAC address of the AP, and
  were masked too. Their real values are lost. The per-trace READMEs list
  them.

PHY, radio and PHY table values were not changed. Values that come from the
board's NVRAM (power tables, gains) and the calibration results are in the
traces, as in the Askey traces.

## Use

```sh
zcat ap-2g.txt.gz > ap-2g.txt
b43trace mmio2ops --format efw ap-2g.txt -o ap-2g.ops
b43trace split-trace --on chanspec ap-2g.ops seg/
```

`--format efw` is needed: the first line of `ap-2g.txt` is
`# ring restarted`, and the format guess reads only the first line.
