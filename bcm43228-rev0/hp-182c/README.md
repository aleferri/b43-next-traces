# HP BCM43228 card (subsystem 103c:182c): an mmiotrace of `wl` on x86

- **Card:** a BCM43228, chip rev 0 (package 8, PCI 14e4:4359, subsystem 103c:182c), with core rev 30, N-PHY rev 16
  (it identifies itself as LCNXN rev 0) and radio 2057 rev 9. The PA is internal. Its sromrev 8 data is in the OTP,
  from word 0x18 of ChipCommon's SROM window on: boardtype 0x182c, `boardflags=0x200`, `boardflags2=0x1800`.
  `srom.txt` holds the 220 words, with the MAC address replaced (see below).
- **Host:** an x86 desktop (Ivy Bridge, per the trace's `PCIDEV` lines). The card is at 04:00.0, BAR0 0xf7300000,
  and `wl` maps 16 KiB of it.
- **Driver:** the x86 hybrid `wl` 6.30.223.248, with ucode 832.122 (`wl-revinfo.txt`, from `WLC_GET_REVINFO`, as
  `wl revinfo` asks for it). The chip was not cold: before its upload, `wl` read the revision of ucode 986.137
  from SHM, left there by an earlier load.
- **Tool:** the kernel's mmiotrace. The original has no `Lost` events.

## What the trace holds

`traces/mmio-attach/attach.txt.gz` has the windows below from the original's 528-1149 s. Each cut starts with a
`MARK <time> cut until <s> s` line. The cuts remove three kinds of span: idle ones (the watchdog only), scans that
repeat an earlier scan from the same home channel, and most of the throughput run. The original holds 17.5 million
accesses; this file has 4.2 million.

| s | what |
|---|---|
| 528-536 | attach, `up` on channel 1, a scan of 1-13, 36-64, 100-140 and 149-165 |
| 551-565 | two `up`s, a scan, an association on 44+48 (centre 46, 40 MHz), keys installed at 556.9 s, the watchdog |
| 582-591 | traffic, a scan from 46/40 |
| 611-621 | traffic |
| 642-648 | a scan |
| 698-714 | two `up`s, an association on 36+40 (centre 38), a scan from 38/40 |
| 725-745 | the home channel moves to 11 (20 MHz) at 732 s and back to 38/40 at 742 s; a scan from 11 |
| 775-779 | to channel 11 at 776 s |
| 897-900 | to 46/40 at 898 s |
| 909-913 | to 38/40 at 911 s |
| 953-957 | to channel 11 at 955 s |
| 1021-1025 | to 149+153 (centre 151, 40 MHz) at 1023 s |
| 1036-1041 | keys installed at 1038.9 s |
| 1059-1066 | a scan from 151/40 |
| 1082-1084 | the start of a throughput run on 151/40 |
| 1102-1109 | a scan during it |
| 1116-1118 | its end |
| 1147-1149 | the end of the capture |

Spur avoidance is on for channel 128 at 20 MHz and for the centre 151 at 40 MHz, and off on every other channel
`wl` tunes here.

## Redactions

The replacements change only the values written. Among the values read, only the SROM's change:

- The card's MAC address is 02:00:00:43:22:28 in the SROM reads (words 0x5e-0x60 of the window), with the CRC
  word read at 0xf3 recomputed (0x7a08 to 0x0c08). It is the same in address match entry 0x20 and in the
  template at 0x48.
- The four access points' addresses are 02:00:00:00:00:01 to 04, in address match entry 0x23 and RCMTA entry 0.
- Every word of the two 128-bit keys that `wl` writes to SHM 0x0f68-0x0f77 and 0x0f98-0x0fa7 is 0x5a5a.
- The ucode upload (10158 writes to 0x164 at 528.143-528.157 s) writes 0, as in the CQ57's trace; the
  initvals that follow it are `wl`'s.
