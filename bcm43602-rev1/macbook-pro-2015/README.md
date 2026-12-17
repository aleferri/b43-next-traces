# MacBook Pro (Early 2015): VFIO bus traces of the BCM43602 under the stock macOS driver

This folder holds a grid of four captures.

## Chip

- BCM43602, chip rev 1, D11 core rev 49.
- The PHY is an AC-PHY rev 18. The radio is 2069 rev 7.
- `wl-revinfo.txt` is not in this folder. No `wl` tool ran on this card.
- `revinfo.txt` holds the same fields. Its values come from a macOS attach trace of 2026-11-28.
- `srom.txt` holds the SROM words read during that attach capture.

## Device

- The card is the built-in card of a MacBook Pro (Early 2015), board P315.
- The PCI ID is 14e4:43ba.

## Capture method

- The host runs Linux with KVM on the same laptop.
- The card is bound to `vfio-pci`.
- QEMU runs the macOS Recovery system of the same laptop as the guest.
- Recovery carries the same Wi-Fi driver as the installed macOS of this laptop.
- All guest disks use `snapshot=on`.
- QEMU passes the card to the guest with `x-no-mmap=on`.
- Thus each BAR access exits to QEMU, and QEMU logs the access.
- QEMU uses the `log` trace backend with `-msg timestamp=on`.
- Each line has the time at which the host handled the VM exit, in seconds.
- This time is not the time at which the chip saw the access.
- The files hold decoded accesses, not the raw QEMU log.
- The format is the output of `b43trace mmio2ops --format qemu-vfio` (b43-next-trace-tools `cc61d2f`).
- One decoder read all phases of a cell in order, because the core list is in the boot phase only.

## Grid

| folder | band | channel | width | status |
|---|---|---|---|---|
| `traces/vfio-sta-2g6-20` | 2.4 GHz | 6 | 20 MHz | captured 2026-12-16 |
| `traces/vfio-sta-5g36-40` | 5 GHz low | 40 (pair 36/40) | 40 MHz | captured 2026-12-15 |
| `traces/vfio-sta-5g36-80` | 5 GHz low | 36 | 80 MHz | captured 2026-12-15 |
| `traces/vfio-sta-5g149-80` | 5 GHz high | 149 | 80 MHz | captured 2026-12-15 |

Each folder holds one capture, split into six files `vfio-<phase>-redacted-ops.txt.gz`:

| phase | content |
|---|---|
| `boot` | driver load, chip bring-up and first scan |
| `sta` | scans, channel setup and join |
| `assoc` | associated station |
| `upload` | iperf3 upload, with background scans |
| `download` | iperf3 download |
| `idle` | associated station without test traffic |

- The grid has no 2.4 GHz 40 MHz cell and no DFS cell. The test AP cannot serve them.

## Redaction

- Kept: BAR0 accesses and PCI config writes.
- Removed: BAR2 (the chip memory window) and all other events.
- The station MAC and the AP MAC are set to 0 in each value that holds a part of them.
- The MAC bytes of every RCMTA row (OBJ accesses with `sel=0x40000`) are set to 0. The flags stay.
- The other MAC addresses of these rows are set to 0 in each value that holds a part of them.
- The SSID is set to 0. Each run of 4 or more printable characters in template and SHM writes is also set to 0.
- Accesses to the key data ports (0x7ca, 0x1e5) are removed.
- The key table at SHM 0x110c-0x141b is set to 0.
- In `srom.txt`, words 0x48-0x4a are 0. These words hold the card MAC address.
- A `BULK` line gives only the address and the length of a block write. It holds no values.
- A value that holds a MAC part by chance is also 0.

## Limits

- All captures come from one card.
- A bus trace does not show DMA content, such as descriptors and frames.
- A bus trace does not show writes that the microcode makes.
