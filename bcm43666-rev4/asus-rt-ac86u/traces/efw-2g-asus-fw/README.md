# ASUS RT-AC86U: the Asus firmware 10.10.122.20 as a 2.4 GHz AP on 1-13

`efw-monitor-dbg` traces of the 2.4 GHz radio (`0000:01:00.0`, BCM43666)
with the router's own Asus firmware, not the 10.28.2 of `../efw-2g`.
Device and the values set to 0: `../../README.md`.

## Firmware, tracer, board file

- Firmware: the Asus 4366c0 image 10.10.122.20 (r683106, FWID
  01-9cc0c14d), cut from the `dhd.ko` of Merlin 386.14_2. Only its
  register accesses are here; the image is not.
- Image: `patch_fw.py` (b43-next-trace-tools commit `dbbc642`, branch
  `efw-heap-search`, in the fork nemethhh/b43-next-trace-tools, not yet upstream) with `--watch
  0x18400000:19 --watch 0x18100000:15 --watch 0x18000600:9 --skip-sel 0
  --skip-sel 8 --records 16384 --block`. No time or DMA records. Module
  of commit `36d7d37` (ring magic `EFM3`), ring 0x310f80.
- Board file: the router's own (`brcmfmac4366c-pcie.asus,rt-ac86u.txt`)
  with `0:ccode` and `0:regrev=0` as below.
- This firmware's ucode is another build: 10902 and 2448 words are
  skipped at each upload (10.28.2: 11150 and 2380).
- Each state is a new hostapd (WPA2, an empty accept list, `noscan`,
  802.11n, `country_code=RO`), 2 dBm, about 22 s per state, beacons only.
  A start is an `up` on the old chanspec, then one on the new chanspec.

## `ap-2g.txt.gz` (2026-12-22)

`0:ccode=RO`. States: 1/20, 6/20, 11/20, 12/20, 13/20, 8+/40, 12-/40,
9+/40, 13-/40, 6-/40, 11-/40. All started (AP-ENABLED, no `brcmfmac`
error). 2545632 records, `seq` 0 to 0x26d80f, no record dropped.
`ap-2g-steps.log` is the step log (`head` = ring head = `seq`, decimal).

| chanspec | `seq` of the `up` on it |
|---|---|
| 0x1001 (1/20) | 0x245b0 |
| 0x1006 (6/20) | 0x59d22 |
| 0x100b (11/20) | 0x903f8 |
| 0x100c (12/20) | 0xc952a |
| 0x100d (13/20) | 0xffcaa |
| 0x180a (8+/40) | 0x134867 |
| 0x190a (12-/40) | 0x16ac1e |
| 0x180b (9+/40) | 0x1a2a1d |
| 0x190b (13-/40) | 0x1d7f5e |
| 0x1904 (6-/40) | 0x20d313 |
| 0x1909 (11-/40) | 0x2439ea |

Values set to 0 at capture: 33031 lines by `mask2.py`, 732 MAC parts and
1036 SSID values by `scrub.py`, 698 Country elements by `ccscrub.py`, 8
SHM reads with a MAC pair. At publication `maskpairs.py` set 2 more SHM
reads to 0.

## Second boot, and four board-file country codes (2026-12-22)

One cold boot, then the same image loaded four times on the radio, each
time with another `0:ccode` in the board file. `ap-2g-ccode-steps.log`
is the step log of all four.

| file | `0:ccode` | states |
|---|---|---|
| `ap-2g-ro.txt.gz` | RO | the states of `ap-2g.txt.gz` in the same order; then 1/20, 13/20, 8 and 14 dBm on the running 13/20 AP, a new 13/20 start at 14 dBm, 8 dBm and a new 13/20 start, 2 dBm, 13-/40, 13/20 |
| `ap-2g-de.txt.gz` | DE | 11/20, 12/20, 13/20, 13-/40, 13/20 |
| `ap-2g-jp.txt.gz` | JP | the same |
| `ap-2g-us.txt.gz` | US | 11/20, 13/20 (refused by the firmware: "Set Channel failed: chspec=4109, -52", no TX), 1/20 |

- All other states started with no `brcmfmac` error. 2 dBm except the
  8 and 14 dBm steps above.
- Records: 3949766 (RO), 1205117 (DE), 1216812 (JP), 520613 (US); no
  record dropped. The DE, JP and US files start with `# ring restarted`.
- The beacons carried the board-file country code; it is set to 0.
- At publication `maskpairs.py` set to 0 more SHM reads: 17 (RO), 4
  (JP).
