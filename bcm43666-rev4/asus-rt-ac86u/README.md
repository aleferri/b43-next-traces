# ASUS RT-AC86U: `efw-monitor-dbg` traces of the 4366c0 firmware

The RT-AC86U is a router with two 4366c0 radios on PCIe: a BCM43666 on
2.4 GHz and a BCM43664 on 5 GHz. The method is the one of
`../../bcm43465-rev4/aruba-ap344`, with the same firmware image and the
same patch options, so the traces can be compared with those.

The 2.4 GHz trace is here. The 5 GHz trace is in
`../../bcm43664-rev4/asus-rt-ac86u`.

## Device

- Host: BCM4906 (arm64), OpenWrt with the RT-AC86U port of
  github.com/Daaboulex/asus-rt-ac86u (`c7e3312`, OpenWrt `9a7dadf`),
  Linux 6.18.66, `brcmfmac`.
- Radios, both PCI id 14e4:4365:
  - `0000:01:00.0`: chip BCM43666 (0xaa92) rev 4, 2.4 GHz.
  - `0001:01:00.0`: chip BCM43664 (0xaa90) rev 4, 5 GHz.
- Both: `PHY_VER` (d11+0x3e0) reads 0xdb21, so AC-PHY rev 33 (0x21).
  Radio registers 0 and 1 read 0x0021 and 0x03eb, the same as on the
  AP-344, whose radio is a 20693. The d11 core revision was not read.
- Firmware: linux-firmware `brcmfmac4366c-pcie.bin` 10.28.2 (r769115),
  md5 `e3bb4457082aa54769253e9168db2269`, the image of the AP-344 traces.
  The port normally runs 10.10.131.116; that image was not traced.
  The `*-asus-fw` folders have the router's own Asus firmware 10.10.122.20
  (FWID 01-9cc0c14d) instead; their READMEs give the details.
- The board NVRAM is the one the port writes at boot from the router's
  own calibration data. A copy, with the MAC addresses set to 0, is in
  `nvram/`.
- No `wl` tool ran on this board, so there is no `wl-revinfo.txt`.

## Traces

| folder | radio | band | states |
|---|---|---|---|
| `traces/efw-2g` | `0000:01:00.0` | 2.4 GHz | 1, 6, 11 at 20 MHz; 1+, 6-, 11- at 40 MHz; one idle of 130 s |
| `../../bcm43664-rev4/asus-rt-ac86u/traces/efw-5g` | `0001:01:00.0` | 5 GHz | 36, 40, 44, 48 at 20 MHz; 36+, 44+ at 40 MHz; 36 at 80 MHz; one idle of 130 s |
| `traces/efw-nvram-2g` | `0000:01:00.0` | 2.4 GHz | 23 runs, one NVRAM variant each: 1 at 20 MHz, 1 `HT40+` |
| `../../bcm43664-rev4/asus-rt-ac86u/traces/efw-nvram-5g` | `0001:01:00.0` | 5 GHz | 29 runs, one NVRAM variant each: 36 at 20, 40 and 80 MHz, or passive scans |
| `traces/efw-rc-override-2g` | `0000:01:00.0` | 2.4 GHz | 24 runs, RC calibration read changed by K |
| `../../bcm43664-rev4/asus-rt-ac86u/traces/efw-rc-override-5g` | `0001:01:00.0` | 5 GHz | 28 runs, RC calibration read changed by K |
| `../../bcm43664-rev4/asus-rt-ac86u/traces/efw-5g-sta160` | `0001:01:00.0` | 5 GHz | a station: 5 joins to a 160 MHz AP on 36 and 100, 3 boots |
| `traces/efw-2g-asus-fw` | `0000:01:00.0` | 2.4 GHz | Asus firmware 10.10.122.20: 1, 6, 11, 12, 13 at 20 MHz; 8+, 9+, 12-, 13-, 6-, 11- at 40 MHz; a second boot; board-file country codes RO, DE, JP, US |
| `../../bcm43664-rev4/asus-rt-ac86u/traces/efw-5g-asus-fw` | `0001:01:00.0` | 5 GHz | Asus firmware 10.10.122.20: 36-48 and 149-161 at 20, 40 and 80 MHz |

All are in the format of `../../bcm43664-rev4/askey-rtv1907/traces/efw-full`:
the lines of `efw-monitor-dbg` (b43-next-trace-tools `f3ed9ba`, ring magic
`EFM2`) as the host module serves them, with gap records.
The override traces also have `# override` lines.
The traces from 2026-12-21 on (`efw-5g-sta160`, `efw-*-asus-fw`) were read with a newer
module (ring magic `EFM3`); their READMEs name the tracer commit.

The experiment folders (`efw-nvram-*`, `efw-rc-override-*`) have one file
per firmware boot, with its step log, and are made for b43-next work: which
NVRAM key changes which register write, and the RC filter values for many
inputs. The NVRAM runs use the image and module of this README. The
override runs use a second image and module (ring `0x312180`), described in
`../../bcm43664-rev4/asus-rt-ac86u/traces/efw-rc-override-5g/README.md`.
Each folder README lists its runs, what each run changed and the runs that
stay local because of their size.

## Capture method

- The firmware image was patched with
  `patch_fw.py --d11 0x18001000 --watch 0x18400000:19 --watch 0x18100000:15
  --watch 0x18000600:9 --skip-sel 0 --skip-sel 8 --records 16384
  --block 0x400000`.
  The extra windows are the VASIP (512 KiB), the core wrappers (32 KiB)
  and the PMU registers (512 bytes).
- The module was built in the OpenWrt tree of the image the router ran.
  Its package was changed only to build for `bcm4908`.
- Only the traced radio was changed. Its netifd radio was set down. The
  module was loaded with `pci=` of that radio, `firmware_class` got a path
  with the patched image, and that one PCI device was unbound from
  `brcmfmac` and bound again. The port loads the board-specific name
  `brcmfmac4366c-pcie.asus,rt-ac86u.bin`, so the patched image had that
  name.
- During the 2.4 GHz trace the 5 GHz radio kept its normal image. During
  the 5 GHz trace the 2.4 GHz radio was unbound from `brcmfmac`.
- The radio's phy went into its own network namespace. A hostapd of our own
  ran there: WPA2, an empty accept list (no station could join), `noscan`.
  `iw ... set txpower fixed 200` (2 dBm) ran before the first start.
- Each state is a new hostapd.
- The trace was read over a wired link to a PC.

## What is not in the files

- The ucode words. The tracer skipped the data port while the object
  select was 0 (PSM) or 8 (PSM-X): 11150 and 2380 words at each upload.
  Each skip is a gap record. This was done at capture time.
- No access to the VASIP window and no access to the PMU window was
  recorded. So there are no VASIP program words.
- Chipcommon was not watched, so there are no SROM or OTP reads.

## Values set to 0

As in `../../bcm43465-rev4/aruba-ap344/README.md`, with the same tools.
The trace was read in full first. Then values were changed on the PC, after
the capture. A changed value is written as `00000000`. The line stays, so
`seq`, the object address and its auto-increment stay right.

- AMT (object select 4): all values of the data port, reads and writes.
- Key table (object select 0xc): all values written.
- Template RAM data (`d11+134`) and SHM data (object select 1) where a MAC
  address of the router is written: each value that holds 2 or more of its
  bytes.
- The SSID: its bytes in the template RAM and SHM writes are 0. The other
  bytes of the same words are kept. The firmware's default `BRCM_TEST_SSID`
  is kept.
- The country code of the Country element (id 7) in the template RAM
  writes: its 2 letters and the environment byte after them are 0.
- Register values and SHM reads that matched 2 bytes of a MAC address of
  the router were masked too. Their real values are lost. The per-trace
  READMEs list them. This step is new here: on the AP-344 only register
  values needed it.

PHY, radio and PHY table values were not changed. Values that come from the
board's NVRAM (power tables, gains) and the calibration results are in the
traces.

## Use

```sh
zcat traces/efw-2g/ap-2g.txt.gz > ap-2g.txt
b43trace mmio2ops --format efw ap-2g.txt -o ap-2g.ops
b43trace split-trace --on chanspec ap-2g.ops seg/
```

`--format efw` is needed: the first line of `ap-2g.txt` is
`# ring restarted`, and the format guess reads only the first line.
