# MacBook Pro 11,3 (Late 2013 / Mid 2014): an mmiotrace of `wl` on x86

- **Card:** the built-in BCM4360, chip rev 3 (PCI 14e4:43a0 rev 03, subsystem 106b:0134), with D11 core rev 42, AC-PHY
  rev 1 and radio 2069 rev 4. sromrev 11, `femctrl` 2, `boardflags3 & 7` = 1, three chains. `srom.txt` holds the
  SROM words `wl` read, from `b43trace mmio2ops --srom`.
- **Host:** the laptop itself, x86_64 (Haswell). The card is at 03:00.0, BAR0 0xc1a00000, and `wl` maps 16 KiB of it.
- **Driver:** the x86 hybrid `wl` 6.30.223.271 (Arch Linux, broadcom-wl-dkms 6.30.223.271-50), on Linux 7.3.11.
- **Tool:** the kernel's mmiotrace, one CPU online, a 512 MB buffer. `overrun`, `commit overrun` and `dropped events`
  are 0, and there are no `Lost` lines. The trace is whole, without cuts: 318416 operations in `b43trace mmio2ops`.
- **Not cold at the attach:** the laptop was shut down for about 2 minutes before the capture, and no driver of the
  card was loaded at that boot. Still, `wl` read the revision of ucode 832.114 from SHM before its upload (its own is
  832.127), regulator control 0 read 0x00200002 and `max_res_mask` 0x1ff. What left them is not known. The first `up`
  resets the chip through `pmuwatchdog` (108.773 s); after it the last two read 0 and 0x13f.

## What the trace holds

`traces/mmio-attach/attach.txt.gz`. NetworkManager and wpa_supplicant were stopped. There is no association and no
traffic. Each step starts with a `MARK` line of the same name.

| mark | s | what |
|---|---|---|
| `load` | 103.6 | `modprobe wl nompc=1`, so mpc is 0 from the attach on |
| `up` | 108.8 | the first `ip link set up` |
| `scan` | 114.0 | `iw dev scan` |
| `idle` | 118.1 | 180 s up without an association, for the watchdog and the periodic calibration |
| `down` | 298.1 | `ip link set down` |
| `up2` | 301.2 | the second `up`, hot |
| `down2` | 311.2 | `ip link set down` |
| `unload` | 313.2 | `rmmod wl` |
| `end` | 313.3 | the end of the capture |

## Redactions

- The card's MAC address is 02:00:00:00:43:60 in the SROM reads (words 0x48-0x4a), with the CRC in word 0xe9
  recomputed. Everywhere else the values that hold a part of it are 0: one write to 0x08ec, four to the template port
  0x0134, three to SHM, and 42 writes and 34 reads in the object window with select 4.
- SROM words 0xb6, 0xb7, 0xbe, 0xbf and 0xc6 are 0 in `srom.txt` and in the trace: they look like data of this one
  board. The CRC in word 0xe9 covers this change too.
- The ucode upload (10850 writes to 0x164 at 108.797-108.820 s) writes 0. The initvals that follow it are `wl`'s.
- The `MAP` line of BAR2 is removed. `wl` maps BAR2 first and does not access it here, and `mmio2ops` takes the first
  `MAP` line as BAR0.

## Limits

- One card, one capture.
- `wl-revinfo.txt` is missing: `wl`'s private ioctl could not be reached on this kernel.
