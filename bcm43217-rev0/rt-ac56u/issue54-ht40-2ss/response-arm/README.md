# RT-AC56U (BCM43217, 2.4 GHz): the core at the response arm, HT40+ against HT20 (aleferri/b43-next#54)

History-mode MMIO matrices (b43-next's `pdtrace`), 0x400-0x9FE (757 registers), each register sampled around the moment the PSM arms
a response (TXE0_CTL, MMIO 0x500, reading 0x4021), half the samples before and half after. A b43-next debug build (a tree from
2026-11-15, with debugfs `pdtrace`), kernel 6.18.64, firmware 784.2; channel 5, HT40+ with noscan, then HT20; the two-stream phone uploading
(`iperf3 -P 4`) the whole time.

- HT40+: 11 PSM watchdogs and 77 controller resets during the capture (the upload at about 1 Mbit/s); some registers trigger less often.
- HT20: no watchdog, no reset, 757 of 757 registers triggered.

`registers.csv` has one row per register: whether the values seen within 10 samples of the arm differ between the two widths, and the
commonest four values in each. Words of MAC addresses known to the rig are written `xxxx`; seven registers that held one of them at any
time (the response's address fields 0x5D0-0x5D4 and four counters) are given as `address register (masked)`. The raw captures are not
published.

At the arm, HT40+ against HT20: the response's frame control 0x5C6 is 0x00D4 (ACK) against 0x00C4 (CTS), its PHY control 0x50C is
0x28C1 against 0x24C1, and the registers 0x508, 0x512, 0x514, 0x522, 0x52A, 0x550, 0x56C, 0x570 and 0x5DA-0x5DE differ (rows marked
`yes`). At HT20 the phone protects its aggregates with RTS and the PSM answers with a CTS; at HT40+ it arms ACKs.
