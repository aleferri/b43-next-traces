BCM4331 MMIO traces with the attach - Netgear R6400 v2 (OTP), DD-WRT r66097M (own build, 128K nvram variant), 2026-12-03
(for aleferri/b43-next#72: cold-attach.sh as posted there, run on the v2)

Board / radio / kernel: R6400 v2, board_id U12H332T30_NETGEAR, BCM4708, kernel 4.4.302-rt232-st78 (the same build as
the v1 traces of 11-12/11-14), 2.4 GHz = eth1, PCIe 0001:01:00.0, BAR0 0x08000000 (16 KiB), BCM4331, HT-PHY,
radio 2059, wl 7.14.164.18. 2.4 GHz SROM in nvram: r6400v2-nvram-radios.txt (pdetrange2g=13, extpagain2g=0;
the v1 has 3 and 1).

Tool: wl-mmio-trap/4-4-arm, the c509fb8 build used on 11-14 (poll_ms=0 attach spin), loaded exactly as in
cold-attach.sh. Script: cold-attach-v2.sh = cold-attach.sh with only D (output dir) and R (ssh helper) changed.
Decoded with reverse-tools/mmio2ops.py (c0db641), --format wl-mmio-trap. Marks are cut to 12 characters by the trap.
No client was associated (open test-ap), so there are no client MAC reads (0x144/0x148) and nothing is redacted.
Note: `killall nas` (without -9) did not stop nas; with the open test-ap that should not matter.

Runs (one cold capture each, drops 0 in all):
  attach-2g11-20: 47484 ops; ops per mark: 'attach-2g11-' 0 / 'attach' 909 / 'ap' 0 / 'chanspec' 0 / 'up' 8619 / 'ssid' 27483 / 'bss-up' 10464 / 'beaconing' 0
     unloaded (emulated 70359, dd 0, foreign 3233, drops 0); on: 11 (0x100b)
  attach-2g11u-40: 58358 ops; ops per mark: 'attach-2g11u' 0 / 'attach' 906 / 'ap' 0 / 'bwcap' 0 / 'chanspec' 0 / 'up' 8734 / 'ssid' 35887 / 'bss-up' 12821 / 'beaconing' 0
     unloaded (emulated 81583, dd 0, foreign 3296, drops 0); on: 11u (0x1909)
  attach-2g6-20: 42576 ops; ops per mark: 'attach-2g6-2' 0 / 'attach' 895 / 'ap' 0 / 'chanspec' 0 / 'up' 8613 / 'ssid' 27545 / 'bss-up' 5514 / 'beaconing' 0
     unloaded (emulated 65521, dd 0, foreign 3456, drops 0); on: 6 (0x1006)
  attach-2g6l-40: 50399 ops; ops per mark: 'attach-2g6l-' 0 / 'attach' 900 / 'ap' 0 / 'bwcap' 0 / 'chanspec' 0 / 'up' 8651 / 'ssid' 35792 / 'bss-up' 5046 / 'beaconing' 0
     unloaded (emulated 73705, dd 0, foreign 2847, drops 0); on: 6l (0x1808)
Channels 1 and 1l were left out (busy channel here); 11, 11u, 6, 6l are the same chanspecs as in the v1 set of 11-12.

What the traces show for the TSSI path (all four runs alike, first `wl up`):
- table 8 (TSSI aux ADC), per core: 0x0b/0x1b/0x2b <- 0x0032 (vmid), 0x0f/0x1f/0x2f <- 0x0000 (gain).
  The v1 attach trace of 11-14 (attach-2x-ch11-ops.txt #2138-2149) has 0x0096 / 0x0000 at the same spots.
- wl then READS table 8 entry 0x1b (gets 0x0032), and writes TXPCTL_N (PHY 0x1e8) 0x0496 -> 0x0396:
  the low byte (TSSI delay) stays 0x96, it does not follow the vmid.
  grep -E 'PHY.WR addr=0x0072 val=0x20[0-2][bf]$' and 'addr=0x01e8' in the *-ops.txt files.

Read-back on the running wl afterwards (b43dump, table 8 read 16 entries at a time; the full 128-entry read gets an
external abort after entry 0x00, as on 11-11):
- ch 11 HT20, 3 reads, identical: entries 0x00-0x2f equal the v1's read of 10-19 except 0x0b/0x1b/0x2b
  (v1 0x0096, v2 0x0032). ch 11u and ch 6: the same table 8 contents.
- TX power control at ch 6 HT20: TXPCTL_N 0x0396, idle TSSI 0x29 (0x1e9 = 0xe929), target 0x5a,
  status 0x8d5a / 0x895a / 0x8b5a (gain index 13 / 9 / 11) - as in our 11-11 read-back under stock DD-WRT.

Also: TRAFFIC (r6400v2-4331-mmio-traffic.zip, traffic-2g11-20-redacted.bin + ops, as the v1's of 11-14)
   Open test-ap, ch 11 HT20, one client (an MT6000 / MT7986 station at about 2 m, -33 dBm, MCS 23). Trap loaded on the
   running wl with autoarm=0, then `on`; marks idle (10 s), upload (iperf3 client -> router, 20 s), idle2 (10 s),
   download (iperf3 -R, router -> client, 20 s), idle3 (5 s), done. With the trap on: upload 111 Mbit/s, download
   123 Mbit/s. 2417787 accesses, drops 0. Script: traffic-v2.sh (client MAC removed).
   Redaction: the REG 0x144/0x148 reads carry the client MAC; all 31893 of each were replaced with 02:11:22:33:44:01
   (redact_macs.py); nothing else changed.
   Note: during traffic wl reads no TX power status (PHY 0x1ed/0x1ee/0x969) at all; 2050 PHY reads in 2.4 M accesses.

Also in this zip: r6400v2-revinfo.txt (wl revinfo: identical to the v1's), r6400v2-nvram-radios.txt (all pci/1/1/ and
pci/2/1/ keys, MAC masked).
