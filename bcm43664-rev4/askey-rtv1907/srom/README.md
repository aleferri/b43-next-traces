# Askey RTV1907 (Fastweb FASTGate): the SROM maps

The SROM rev 13 maps of the firmware's `/etc/wlan`, as they are there: the
board keeps them as files, little-endian words, 590 each. Of the radios the
image knows, the BCM4365, BCM4366 and BCM43664; `RTV1907VWC1` to `VWC3` are
the board's variants, the others the generic ones. Their CRC byte does not
match, as on the image's rev 11 maps. The MAC address words are zero.

b43-next's `test/sprom` decodes them (`make check-rtv1907`).
