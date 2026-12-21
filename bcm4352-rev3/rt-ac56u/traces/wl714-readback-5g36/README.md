# RT-AC56U BCM4352: wl 7.14's own microcode, register read-backs

The RT-AC56U's 5 GHz radio is a **BCM4352**, chip rev 3 (package 1, PCI 14e4:4360). It has an 802.11 core rev 42 and
an AC-PHY. These are read-backs of that core under **DD-WRT build 67067** and its `wl` **7.14.164.18 (r692288)**, the
driver of the R7000 and RT-AC56U boards in Revèrbd. The core runs `wl`'s own microcode, the build that reports
UCODEREV 0x03a0 / 0x2716 in Revèrbd. Under DD-WRT the radio is `eth2`, PCIe 0002:01:00.0, BAR0 0x40000000. Under
OpenWrt it is 0001:01:00.0.

They were taken for Revèrbd's corerev 42 model (aleferri/b43-tools#26):

- what SPR 0x290 does while frames are received;
- what the SPR 0x150-0x157 block does while frames are queued;
- SPR 0x320 at TBTT;
- the RX header as the DMA writes it.

## How

The sampler is `scripts/mmiosample.c`, a static ARM binary built by `scripts/build.sh`. It runs on the router and maps
BAR0 through `/dev/mem`. It only reads: no write to the BAR, the configuration space or RAM.

- It refuses MMIO 0x7CA (SPR 0x1E5, the key data port).
- It refuses every offset outside 0x180-0x186, 0x400-0x9FE and 0xA00-0xBFE, so the SHM ports (0x160-0x16E) are out of
  reach and no shared memory is read.
- It reads the BAR0 window (config 0x80) at the start, every 65536 loops and at the end. A sample taken while the
  window was not the D11 core (0x18001000) would carry a `!`. None does.
- Time base: CLOCK_MONOTONIC in ns, and the chip's TSF low word (MMIO 0x180) read with every sample.

`scripts/measure-ddwrt.sh` ran on the router (2026-12-20):

1. `eth2` up as a bare open AP `cr42-test`: `wl radio on`, `ap 1`, `chanspec 36/20` (0xd024), `up`, `ssid`.
   192.168.77.1/24 on `eth2`. WAN disabled.
2. A OnePlus Nord 2 two-stream phone served as the station. It scanned during `w1` / `mw1`. During `w2` / `mw2` / `r`
   it joined the open SSID (it shows in `wl assoclist`), and `ping -b` sent broadcast pings to 192.168.77.255 every
   50 ms.
3. The radio went down only after every sampler had exited.

The router was reached over telnet (DD-WRT's sshd did not start: no entropy on its 4.4.302-rt kernel).

## Files

| file | what | phase |
|---|---|---|
| `m0.txt` | matrix, 3 passes | AP up, idle |
| `w1.txt` | watch, 20 s | the phone scanning |
| `mw1.txt` | matrix, 10 passes | the phone scanning |
| `w2.txt` | watch, 20 s | broadcast pings, the phone joining |
| `mw2.txt` | matrix, 10 passes | the same |
| `r.txt` | RX headers, 10 s | the same |
| `m1.txt` | matrix, 3 passes | pings running |
| `m2.txt` | matrix, 3 passes | idle again |
| `wl-start.txt`, `wl-traffic.txt`, `wl-end.txt` | `wl` status, chanspec, assoclist and the dumps this `wl` refuses; the last 200 lines of `dmesg` | start, after the traffic, end |
| `measure.log` | the script's trace | |

Formats:

- **matrix:** `pass t_ns tsf off value`. One full pass reads 0x400-0x7FE without 0x7CA, then 0x800-0x9FE: 767 words.
- **watch:** `t_ns tsf off old new`, one line per change. The first line for each offset gives its first value (`-`).
  The watched offsets are 0x920, 0x40A, 0x6A0-0x6AC and 0xA40, read in a tight loop: about 11 us per loop of 10 reads
  and the TSF, 1835008 loops in 20 s.
- **RX headers (`r.txt`):** `t_ns tsf desc addr w0 .. w15`. RX DMA FIFO 0's descriptor pointer (0x230) is polled.
  Whenever it moves, the first 32 bytes of the buffer of each descriptor it passed are read from RAM. That is 493
  frames in 10 s. 32 bytes stop short of the frame's addresses.

SPR n is MMIO 0x400 + 2n.

Redacted: the values of MMIO 0x5CA-0x5DA (SPR 0x0E5-0x0ED, the template modification values, which carry a frame's
addresses) in the matrices, as `xxxx`. MAC addresses in the `wl` and `dmesg` output are `(mac)`.

## What they show

These are read-backs; the microcode's writes are not observed directly.

- **SPR 0x290 (0x920)** reads 0x0000 in every sample: both watches, all 39 matrix passes. Meanwhile RX DMA FIFO 0 took
  493 frames in 10 s (`r.txt`). Under b43-next with 784.2 or with the open ucode on the same chip it reads 0x0001.
- **SPR 0x150-0x157 (0x6A0-0x6AE)** never change: 0x0000, 0x82D5, 0x000F, 0x0000, 0x05DC, 0x001F, 0x05AA, 0x82D5.
  This holds through queued broadcast frames, the phone's authentication and association, and every pass. Under this
  microcode in Revèrbd the ucode writes 0x151 = 0, 0x152 = 0, 0x153 = 0x8000 and 0x150 = 2 for a queued frame, then
  polls 0x150. On the chip none of that shows at an 11 us sampling period.
- **SPR 0x320 (0xA40)** never reads with bit 15 set; it reads 0x0000 or 0x0001.
  - It rises to 1 at arbitrary times: 3 times in `w1`, 8 times in `w2`.
  - It falls to 0 only 14 to 35 us after a TBTT. The beacon interval is 102400 us, so TBTTs fall on TSF multiples of
    0x1000 in the low 16 bits. The falls are at 0x800E, 0xA00E, 0x3016, 0xC014 and so on.
- **SPR 0x005 (0x40A)** goes to 1 for 20-35 us about ten times a second in both watches, then back to 0. The rate is
  the same with and without the pings. Its rises do not line up with TBTTs.
- **RX headers (`r.txt`)**, words as the DMA left them:
  - w0 is 0 in 485 of 493.
  - w2 0x2C21 / 0x2421 / 0x2C25 (PHY RX status 0; bits 1:0 = 1, OFDM).
  - w3 0x0003.
  - w4 0xXX00 and w5 0x80XX: the high byte of w4 and the low byte of w5 look like per-core power in dBm, -90 to -36.
  - w6 0xYY80.
  - w7 0 to 6.
  - w8 0x8004.
  - w9 0xNN06, with NN counting up frame by frame.
  - w10 a time.
  - w11 the chanspec, 0xd024.
  - w12 a time.
  - w13 0x03NN.
  - w14 and w15 repeat w4's byte.
