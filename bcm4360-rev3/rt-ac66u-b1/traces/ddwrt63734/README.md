# RT-AC66U B1, wl 7.14 under DD-WRT build 63734 (2026-12-24)

ASUS RT-AC66U B1 (BCM4708/47094, two BCM4360 rev 3, radio 2069 rev 4). DD-WRT build 63734, kernel
4.4.302-rt232-st71, its own `wl.ko` (7.14.164.18). eth1 = 2.4 GHz (BAR0 0x08000000), eth2 = 5 GHz (BAR0 0x20000000).

Captured with wl-mmio-trap (4-4-arm, `fsr_info_fn7=0x8057028c init_mm_addr=0x80576c28`), decoded with b43-ac-wip
`reverse-tools/mmio2ops.py --format wl-mmio-trap-arm`. The MAC addresses of the B1's interfaces and of the station
(an RT-AX53U, mt76) are masked as `XXXX` in every value field where they appear as a 16-bit word, either byte order.

## sideband/ - one cold capture per chanspec

The sequence of trapcap.sh (b43-ac-wip `test/`): `wl` reloaded untraced, `wl down`, trap on, then
`ap 1`, `bw_cap 2g|5g` (3 / 7), `radio on`, `mark chanspec` + `chanspec X`, `mark up` + `up` and 10 s, `mark ssid` +
`ssid test-ap`, `mark bss-up` + `bss up` and 10 s, `mark beaconing`, off. Ops from `mark 'up'` on are the bring-up.

| file | chanspec | primary in the block |
|---|---|---|
| cold-2g2l-40 | 2l (0x1804) | lower |
| cold-2g6l-40 | 6l (0x1808) | lower |
| cold-2g6u-40 | 6u (0x1904) | upper |
| cold-2g10u-40 | 10u (0x1908) | upper |
| cold-2g11u-40 | 11u (0x1909) | upper |
| cold-5g36l | 36l (0xd826) | lower |
| cold-5g40u | 40u (0xd926) | upper |
| cold-5g36-80 .. cold-5g48-80 | 36/80 .. 48/80 (0xe02a .. 0xe32a) | sideband 0 .. 3 |

6l / 10u and 2l / 6u share their 40 MHz block, so their difference is the sideband alone: besides SHM 0x00a0
(the chanspec), SHM 0x00ce and IHR 0x06c8, wl's chanspec tail writes PHY 0x0164 bit 4 = sideband (40 MHz) and
PHY 0x030f bits 15:14 = sideband index (40 and 80 MHz): 0x0887 / 0x0040 on lower primaries, 0x0897 / 0x4040 on
upper ones, 0x030f 0x0040 / 0x4040 / 0x8040 / 0xc040 on 36/80 .. 48/80. b43-next#168.

## traffic/ap-tx-5g36-20 - the AP transmitting

eth2 as an open AP on ch 36 at 20 MHz, the station associated, then under the trap (marks `traffic-start` /
`traffic-end`) 30 s of `iperf3 -R` from the station (the B1 sends: 34.3 Mbit/s, the trap's own cost included) and
1 s pings. 330808 emulated accesses: wl's host-side TX path (DMA, TX status, AQM) on core rev 42, the reference
for the open ucode's TX starvation on the RT-AC56U's BCM4352 (b43-next#18, item 33).
