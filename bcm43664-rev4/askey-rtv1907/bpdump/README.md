# The FASTGate's 4366c0 backplane, after dhd

`after-dhd.txt`: trace-tools' `efw-bpdump -u 0000:01:00.0` on the RTV1907
(BCM63138, BCA 3.4.11-rt19), after `rmmod dhd`. The router boots dhd
before ssh is up, so this is the state dhd leaves, not the reset state;
the 4365E on a D-Link DIR-885L (OpenWrt, same die, r4) has the same EROM
and can give the cold one.

Format: trace-tools' `src/efw-bpdump/README.md`. `????????` is a read the
chip answered with an error.

| | |
|---|---|
| chipid | `0x1004aa90`: 0xaa90 (43664) rev 4 |
| capabilities | `0x58400009`, the same as the 4365E's |
| sromcontrol (cc 0x190) | `0x25` |
| PCI IDs | 14e4:4365, subsystem 14e4:4365; BARs 32 KiB, 8 MiB, 1 MiB prefetchable |
| EROM | 94 words: ChipCommon 58, D11 65 (two master agents), SYSMEM 3, PCIe2 22, ARM CA7 2, PMU 31, GCI 7, 0x83b 33 at 0x18400000 |
| SYSMEM | ROM 0x0 + 0xc8000, RAM 0x200000 + 0x400000; coreinfo `0x4d`, bank 0's info `0x0f0003cf` |
| PMU | capabilities `0x285c4e1f` (rev 31, 14 resources), min/max resource masks `0x1bf`/`0x3fbf`, the resource, chip control, regulator and PLL tables |
| agents left by dhd | D11, SYSMEM, CA7 in reset; 0x83b out of reset, unclocked; ChipCommon and PCIe2 up |

What answers with errors in that state: ChipCommon's OTP registers
(0x10-0x1c), scattered registers up to 0x1ec and all after, the PMU core
but 0x600-0x7ff, GCI's second
page from 0x18007800 (above the OTP controller), PCIe2 but its registers,
its configuration space (0x400) and the block at 0x800, SYSMEM's
registers but a few. The first error is in the default slave's log
(0x1810890c: `0x18000010`) and in PCIe2 0x44; the reads leave the PCI
status' signaled target abort and the PCIe device status' error bits set.

The ROM (0x0, 0xc8000 bytes, all read) is not here: 819200 bytes, sha256
`ef59d857107d7d4287afb51e81173ed6d65dc1e0bc3ff01e0325dedae6175f79`.

`after-dhd-2.txt` is a later read, with the agents in the same states and the
same ROM. Its EROM read runs to the end marker: `after-dhd.txt` stops two
words short, before the last descriptor, the 0xfff core's slave wrapper at
0x1810b000, which `after-dhd-2.txt` dumps as `swrap-fff`. It also has
SYSMEM's bank table. Otherwise the two differ in `clk_ctl_st` (0x1e0 of
ChipCommon, PCIe2 and SYSMEM, PCI config 0xa8): bits 19-16 are 0xb here,
HAVEALP, HAVEHT and BP_ON_HT, where `after-dhd.txt` has 0x7 (BP_ON_ALP), and
0x3 for SYSMEM and config 0xa8; in ChipCommon 0x60 and 0x64, and in a few PMU
registers (status, timer, res_req_timer, xtalfreq, 0x740).
