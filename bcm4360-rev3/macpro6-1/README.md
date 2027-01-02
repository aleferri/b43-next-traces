# MacPro6,1 · Apple BCM4360 rev 3 · first wl attach

- PCI 14e4:43a0 rev 03, subsystem 106b:0135, board revision 0x1404.
  ChipCommon rev 43 and D11 rev 42 in EROM. D11 offset 0x03e0 read
  0xcb01 (AC-PHY rev 1). Radio registers 0 and 1 read 4 and 0x2069.
- Stock x86 hybrid wl 6.30.223.271 r587334 on Arch Linux 6.18.71-2-lts.
  Following power-off there was no earlier WLAN driver attach on this boot.
  Initial SHM reads of 0x0340 and 0x0072 do not establish a clean reset
  or the firmware version running after attach.
- SROM rev 11, 234 contiguous words, original CRC verified. FEM control
  1, boardflags3 low three bits 0, TX and RX masks 7, both antenna masks 7.
  These are programmed selectors. The capture does not establish physical
  wiring, a FEM table upload, calibrated output or negotiated streams.

## traces/mmio-attach/attach.txt.gz

Linux mmiotrace with CPU 0 online, 524291 KiB read back. Stock load only.
Wi-Fi disabled and the device unmanaged. No interface up, scan, association,
traffic, hot reinitialization or unload was requested. No runtime calibration
or RF silence claim. No revinfo ioctl, microcode upload or firmware files.

| Seconds | Marker |
| --- | --- |
| 232.262409 | reader_ready |
| 232.405452 | load |
| 232.619143 | attach_return |
| 234.620572 | attach_end |

The original reader counted 911 events, including four markers, two mappings,
651 reads and 254 writes. No Lost lines, overruns, commit overruns or drops.
All 905 accesses used the second mapping (BAR0, 16 KiB). The unused first
mapping was BAR2 (2 MiB). Both mappings remain in their original order.
The target PCI BAR0 aperture is 32 KiB. The driver mapped only 16 KiB.

## Decoding

Use a decoder that selects BAR0 from PCIDEV or explicitly selects the
second mapping. A first-MAP decoder misses all 905 accesses. With the
companion trace-tools changes installed, run in a
fresh scratch directory using the absolute path to this board as BOARD.

```sh
gzip -dc "$BOARD/traces/mmio-attach/attach.txt.gz" > attach.txt
b43trace mmio2ops attach.txt --bar0 0xa0200000 -o attach.ops --srom exported.txt
diff -Z "$BOARD/srom.txt" exported.txt
```

Expect 882 operations including four markers. The chip ID is 0x15034360.
ChipCommon SROM control read 0x23 before the sequential image reads,
then 0x33 and 0x23. This supports an external SPROM source. Later OTP
traffic alone cannot establish an override.

## Frontend and calibration inputs

In `srom.txt`, the decoder labels rows by zero-based decimal word offset,
so `srom[008]` starts at byte offset `0x010`.
Board flags are 0x10001001, 0x00000002
and 0. Words 85 and 86 are 0x08d1 and 0x00d1. Both encode positive TSSI
slope, external PA gain code 0 and PD gain code 13. Two-range TSSI and
PAPD flags are clear. Antenna switch and gainctrlsph fields are zero.

The three 20-word blocks at 108, 128 and 148 each contain one 2 GHz
and four 5 GHz PA triplets. All 45 coefficients are present. Maximum
power codes are 0x4c on 2 GHz and 0x48 in all four 5 GHz ranges.
These codes do not establish permitted transmit power. The 2 GHz and
low 5 GHz RX fields encode bypass 1, isolation 7 and LNA gain 4 and 3
respectively. Mid/high RX words 112, 132 and 152 are 0xffff.

RPCAL words 182, 183, 190, 191 and 198 are populated. Thermal correction
word 89, TSSI floors 95–99 and 2 GHz 40 MHz PD word 100 are 0xffff.
Treat erased fields as unknown even where a validity bit reads as set.
Packed offsets, rate tables and thermal fields are retained verbatim.
No runtime calibration completion or absolute RF measurements are available.

## Public copy

Only the target PCIDEV row remains. Both MAP virtual addresses are zero.
The 64 post-image OTP program reads at offset 0x18 were masked with
0x80000fff to retain busy and address bits without OTP payloads.
In both the trace and srom.txt, words 72–74 contain a synthetic local MAC
(02:00:00:00:00:01). The high byte of word 233 was recomputed over the
preceding 467 bytes in little-endian word order. All other SROM bytes
are unchanged. The original and public images independently pass CRC.
Whitespace and numeric formatting were normalized and gzip mtime set
to zero. Use this for offline comparison only. Do not flash the image.
