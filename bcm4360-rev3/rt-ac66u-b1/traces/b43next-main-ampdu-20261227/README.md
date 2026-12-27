# RT-AC66U B1, b43-next main: 784.2 and the open ucode sending A-MPDUs (2026-12-27)

ASUS RT-AC66U B1 (two BCM4360 rev 3, core rev 42, radio 2069 rev 4), OpenWrt with the kernel bus. 5 GHz radio as AP on
ch 36, an RT-AX53U (mt76) station. b43-next main 75ff38b2 with #188 (`opencap-noagg` 1ed086f8). TX block ack
sessions are on: the A-MPDU members carry the AC header's aggregate bit (mac_ctl_lo bit 6). The MAC addresses of the
AP, its BSS and the station are masked: `xxxx` where they appear as a 16-bit register value (either byte order), and
`02 00 00 00 00 0N` in the frame bytes. The key data port (MMIO 0x7CA, SPR 0x1E5) is left out.

Microcode: 784.2 `ucode42.fw` md5 ba65b659272b5f9c8d31cd1b2122f77e. The open ucode is the release source with the
test flags PLCPAQM LSIG321 HDRDLY=10 HWCMPDUTMO SENDWD40 SENDWD40FLUSH BMCIDLE STATTRIES AMPDUSEQ42 HTPLCPAM42 AQMHT42
(md5 0e6e72af63585e738864b1da201f0445). Its aggregates fault at the PHY on this chip and pass no data.

## txmtx/ - every MMIO register while the PHY transmits

A debug build with a test-only debugfs `pdtrace` (from our test trees, not in b43-next; history mode, trigger `0x60000006`, read-back register 0x418). For each
16-bit register of MMIO 0x400-0x7FE and 0x800-0x9FE, a history of up to 400 samples around a transmission during a
UDP flood to the station (auto rate). Rows: index, TSF low word, phydebug (MMIO 0x158; 0x31 = transmitting), the
register's value, then the read-back register's. `idle-*` is one read of every register before the flood. Runs in
ABBA order:

| file | microcode | addresses with the PHY transmitting in the history |
|---|---|---|
| tx-784-1-ht20 | 784.2 | 758 of 758 |
| tx-open-ampdu-2-ht20 | open | 365 of 758 |
| tx-open-ampdu-3-ht20 | open | 398 of 758 |
| tx-784-4-ht20 | 784.2 | 758 of 758 |

## txhdr/ - the TX headers and frames b43-next builds for A-MPDU members under 784.2

The first 16 members after the station joined: the 128-byte AC TX header (`b43i33hdr`), the frame's first 64 bytes
(`b43i33frm`) and its length (`b43i33len`), as `print_hex_dump` lines. HT20 on ch 36 (auto rate and fixed MCS 7)
and VHT80 on ch 36/80, two runs each. They are the input for a vchip run of an aggregate (b43-tools `txe.py`).
