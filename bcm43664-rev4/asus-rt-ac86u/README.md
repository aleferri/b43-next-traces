# ASUS RT-AC86U: `efw-monitor-dbg` trace of the BCM43664 firmware

The 5 GHz radio of the RT-AC86U is a BCM43664 rev 4, like the radio of
`../askey-rtv1907`. Its trace is in `traces/efw-5g`. The experiment traces
are in `traces/efw-nvram-5g` (NVRAM variants) and `traces/efw-rc-override-5g`
(RC calibration with a read override). `traces/efw-5g-sta160` has the
firmware as a station that joins a 160 MHz AP.
`traces/efw-5g-asus-fw` has the router's own Asus firmware 10.10.122.20.

Device, firmware, capture method and the values set to 0 are the same for
both radios of the router: `../../bcm43666-rev4/asus-rt-ac86u/README.md`.

## devid sweep

`devid-sweep.txt`: one firmware boot of this radio for each `1:devid` from
0x4300 to 0x43ff (`W43xx` = devid 0x43xx; all other keys as
`../../bcm43666-rev4/asus-rt-ac86u/nvram/base.txt`, where `1:devid` is
0x43c5). Each line has the channels that the firmware gives to
`brcmfmac`, from `iw phy info` (`enabled` = not disabled). Firmware: the
patched 10.28.2 image of the NVRAM runs, as the scripts put it in place (not
checked again at the time of the sweep). No trace was read. 256 of 256 boots
worked. Result: 195 IDs
give 2.4 GHz only, 22 give 5 GHz only and 39 give both bands. In the 4366
range (0x4360-0x436f, 0x43c0-0x43cf) only 0x4367, 0x43c0, 0x43c3 and 0x43ca
give both bands, and 0x43c2, 0x43c5 and 0x43cc give 5 GHz only.
