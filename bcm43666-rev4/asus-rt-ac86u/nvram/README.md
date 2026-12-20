# ASUS RT-AC86U: board NVRAM of the two 4366c0 radios

- `base.txt`: the board NVRAM file that `brcmfmac` loads
  (`brcmfmac4366c-pcie.asus,rt-ac86u.txt`), copied from the router on
  2026-12-19. `0:` keys are the 2.4 GHz radio, `1:` keys the 5 GHz radio.
  The two `macaddr` values are set to 0. Nothing else is changed. Every
  override run used this file.
- `variants.txt`: the NVRAM of each run in `../traces/efw-nvram-2g` and
  `../../../bcm43664-rev4/asus-rt-ac86u/traces/efw-nvram-5g`, as the keys
  that differ from `base.txt`. To rebuild a variant, take `base.txt`, set
  each `key=value` line and remove each `-key`.

No serial number, WPS PIN, key, password or SSID is in these files.
