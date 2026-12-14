# Askey RTV1907 (Fastweb FASTGate): `efw-monitor-dbg` trace of the BCM43664 firmware's init

`init3.txt.gz` has the accesses the chip's own ARM (Cortex-A7) makes to the
d11 register window while the stock firmware boots, as `efw-monitor-dbg`
(b43-next-trace-tools, branch `tracer-v2`) serves them on debugfs. The line
format is in that tool's README. It is not a host bus capture: the host
driver's own accesses, the ucode's and DMA are not in it.

## Device

- ARM BCM63xx host (`arch/arm/plat-bcm63xx`), kernel `3.4.11-rt19`. `/etc/wlan` has the SROM maps
  `bcm43664_RTV1907VWC{1,2,3}_map.bin`.
- `wl0` is a BCM43664 (chipnum 0xaa90), chip rev 4, d11 core rev 0x41, PHY
  type 0xb rev 0x21, radio rev 0x2103eb: `../../wl-revinfo.txt`.
- Driver: `dhd.ko` "Dongle Host Driver, version
  7.14.164.307.cpe4.16L05.1-kdb".
- Firmware: `/etc/wlan/dhd/4366c0/rtecdc.bin`, `10.10.122.309 (r673690)`,
  trailer `Version: 10.10.122.53`, FWID 01-ec09f002, Ucode 1128.13905. The
  134 distinct RAM PCs of the trace (0x2xxxxx) all hold, at `pc - 0x200000`
  in that file, the instruction the trace records; the other PCs are in ROM.

## The trace

- `seq` 0 to 0x8756 and no `# ring restarted`: one firmware boot, traced
  from its first d11 access.
- The two uploads of the two ucodes are gap records, as in `../efw-full`:
  10786 words of the PSM's and 2168 of the PSM-X's each time. The other
  8739 records are all there.
- The ring held 16384 records, and filled 33 times: 86414 records dropped
  in all. The `# dropped N records, ring full` lines, after the second
  upload's PSM gap record, stand where the reader noticed the drops, not
  where they happened: each hole is a ring later, before `seq` 0x79e9 to
  0x7f29, in the PHY init. The only two table ID writes (PHY 0x0d) of the
  trace without the offset write after them, at 0x7ae4 and 0x7d06, are right
  before two of those holes.
- Only the d11 window was watched; no other window appears.
- The 9 lines with value `--------` are `STRH lr` to `d11+54a` (pc
  0x24330e): the tracer records the value of r0-r12 only.
- No address to redact: template RAM gets the firmware's defaults,
  00:10:18:f1:f2:f3 and SSID `BRCM_TEST_SSID`, and nothing non-zero is
  written to the AMT (object select 4).
