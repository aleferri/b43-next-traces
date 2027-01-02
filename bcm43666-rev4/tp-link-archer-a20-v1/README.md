# TP-Link Archer A20 v1: `efw-monitor-dbg` traces of the BCM43666 firmware

The Archer A20 v1 is a router with three BCM43666 rev 4 radios on PCIe, all
driven by one stock `dhd` module. The A20 host support is from
aleferri/b43-next-trace-tools#8. The stock `dhd` is unloaded and loaded again
with `firmware_path` pointing to a patched copy of its embedded image, so only
the selected radio takes the patched firmware and the other two stay on stock
embedded firmware. Only the 5 GHz radio 0 is traced here; the 2.4 GHz radio 1
and the second 5 GHz radio 2 are not.

## Device

- Host: BCM4908 (arm64), Linux 4.1.27 aarch64, stock Broadcom `dhd`
  1.363.45.84015 (r676423), `dhd.ko` md5
  `d618fb7b366617ba328e97f71e766155`. The board is shared with the
  Archer C4000 v2.
- Radios, all PCI id 14e4:4365:
  - `0000:01:00.0`: chip BCM43666 (0xaa92) rev 4, 5 GHz, `eth6` (`wl0`).
  - `0001:01:00.0`: chip BCM43666 (0xaa92) rev 4, 2.4 GHz, `eth7` (`wl1`).
  - `0002:01:00.0`: chip BCM43666 (0xaa92) rev 4, 5 GHz, `eth8` (`wl2`).
- d11 core revision 65 (0x41), AC-PHY rev 33 (0x21).
- Firmware: the router's own image embedded in `dhd.ko`, 4366c0-roml
  10.10.122.20 (r683106), FWID `01-cee2c647`, ucode 1128.17405. The stock
  root filesystem has no `rtecdc.bin`.

## Traces

| folder | radio | band | states |
|---|---|---|---|
| `traces/efw-5g` | `0000:01:00.0` | 5 GHz | firmware boot, then AP: 36/20, 48/20, 36/40, 36/80, 149/20, 153/20, 157/20, 161/20, 149/40, 157/40, 149/80, 153/80, 157/80, 161/80 |

It is in the format of `../../bcm43465-rev4/aruba-ap344/traces/efw-5g`:
the lines of `efw-monitor-dbg` as the host module serves them, with gap
records. This trace was read with the A20 EFM3 relayout tracer of
aleferri/b43-next-trace-tools#8, branch `a20-arm64-dhd-hook` at commit
`04be23a` (ring magic `EFM3`), ring `0x316fe0`. The tracer binary md5 is
`77ad399d211dd9cb9e116dc7209da8ce`, the module md5 is
`de36e4035c1fe5b5b9d5c40a2f955f00` and the patched image md5 is
`71298ba1aef1c39f756a1c149938bce6`.

## Capture method

- The firmware image was patched with `patch_fw.py` from that commit:
  `--d11 0x18001000 --watch 0x18400000:19 --watch 0x18100000:15
  --watch 0x18000600:9 --skip-sel 0 --skip-sel 8 --records 16384
  --block 0x10000000 --heap-literal 0xeb218 --entry-literal 0xd0`.
  The `p_block=0x10000000` bound makes the tracer wait for the reader when
  the ring is full instead of overwriting or dropping records. The image is
  1,142,804 bytes (stock 1,138,908); only six documented words differ. The
  relayout keeps the trampoline, DABT and PABT entries at 0x178, 0x2a8 and
  0x3ac, and the ring at `0x316fe0` holds 16384 20-byte records. The extra
  windows are the VASIP (512 KiB), the core wrappers (32 KiB) and the PMU
  registers (512 bytes). No time, TX descriptor or frame copy records.
- The module was built out of tree against the board's Linux 4.1.27
  kernel. It adds the `ioctl_timeout_ms` parameter used here. The module
  resolves dhd's writable `dhd_ioctl_timeout_msec` data symbol; after the
  persisted health validation and gate-open checks it raises dhd's ioctl
  response timeout from 2000 ms to 60000 ms so zero-drop firmware
  backpressure can drain the ring without dhd failing with `-110`.
- The boot was checked before capture with `printk` at `1 4 1 7`,
  `dhd_console_ms=250` and the stock module loaded with an empty
  `firmware_path`. Only the traced radio was changed: the stock `dhd`
  module was unloaded, the monitor was loaded with `ring=0x316fe0
  d11=0x18001000 dhd=1 pci=0000:01:00.0 poll_ms=1 start_delay_ms=0
  ioctl_timeout_ms=60000`, and the stock `dhd` module was loaded again with
  `firmware_path` pointing to the patched image. Only radio 0 took that
  external image (`match=1`); radios 1 and 2 kept the embedded stock
  firmware (`match=0`, empty firmware path). The gate stayed closed
  (`read_allow=0`) through the load and was opened only after the persisted
  health validation of the selected radio's interface, MAC, PCI state,
  watchdogs and dmesg; it was never reopened after a failed probe.
- The boot-init trace was read from firmware download to the end of the
  `dhd` module init with one managed `dd` reader (`bs=98304`). Then a
  managed FIFO/gzip reader drained the same ring while the stock `wl`
  took `eth6` through AP setup and the 14-state sweep. Setup was
  `wl status`, `down`, `ap 1` and `country`; for each state the commands
  were `down`, `chanspec`, `up`, `ssid`, `bss up`, 20 s settle, and
  `chanspec` and `bss` query. All 14 states reached `bss up` and the
  radio was left down. No station joined and no traffic was sent; only
  channels 36 to 48 and 149 to 161 were used, no DFS. The SSID and country
  command values are redacted as `<ssid>` and `<country>` in
  `ap-5g-steps.log`.
- The AP ring did not drop any record. The tracer reported 34615 full-ring
  waits, the longest 13265593 polls; the 60000 ms dhd timeout covered the
  bounded stalls. After the sweep a managed stop reader took the remaining
  trace. The stop order was: start the stop reader, validate dmesg,
  `rmmod dhd`, stop the reader, `rmmod efw_monitor_dbg`. The trace was
  archived and downloaded over the wired link, then the router was
  physically cold power cycled; the downloaded trace was combined and
  masked on the PC. `restore` is refused after a capture that requires a
  cold cycle. The flash was not written.

## What is not in the files

- The ucode words. The tracer skipped the data port while the object
  select was 0 (PSM) or 8 (PSM-X): 10902 and 2448 words at each upload.
  Each skip is a gap record. This was done at capture time. There were 15
  uploads (one at the firmware boot and one in each AP state), so 30
  upload gaps and 200250 skipped records.
- No records were dropped. The final counters show `dropped 0`,
  `waits 34615, the longest 13265593 polls`, `override 0` and
  `txd lost 0`. There are no drop gap records.
- Chipcommon was not watched, so there are no SROM or OTP reads.
- The VASIP, core wrapper and PMU windows were watched; the trace holds
  any accesses they had. No access was recorded in the VASIP or PMU
  window; the core wrapper window has 62077 records.
- There are no `# ring restarted` lines and no `# override` lines.

## Values set to 0

The trace was read in full first. Then values were changed on the PC,
after the capture. A changed value is written as `00000000`. The line
stays, so `seq`, the object address and its auto-increment stay right.

- AMT (object select 4): all values of the data port, reads and writes.
- Key table (object select 0xc): all values written.
- Template RAM data (`d11+134`) and SHM data (object select 1) where a
  MAC address of the router is written: each value that holds 2 or more
  of its bytes.
- The SSID: its bytes in the template RAM and SHM writes are 0. The
  other bytes of the same words are kept. The firmware's default
  `BRCM_TEST_SSID` is kept.
- The country code of the Country element (id 7) in the template RAM
  writes: its 2 letters and the environment byte after them are 0. The
  other bytes of the element are kept. There is no Country element in
  the SHM writes.
- Register values and SHM reads that matched 2 bytes of a MAC address of
  the router were masked too. Their real values are lost. The per-trace
  README lists them.

PHY, radio and PHY table values were not changed. Values that come from
the board's NVRAM (power tables, gains) and the calibration results are in
the traces.

## Use

```sh
zcat traces/efw-5g/ap-5g.txt.gz > ap-5g.txt
b43trace mmio2ops --format efw ap-5g.txt -o ap-5g.ops
b43trace split-trace --on chanspec ap-5g.ops seg/
```
