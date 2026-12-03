#!/bin/bash
# R6400 v2 BCM4331 traffic capture (as the v1's of 11-14): trap on the running wl (autoarm=0), open test-ap ch 11 HT20,
# MT6000 sta0 (phy0, 2.4 GHz) as the only client, iperf3 to the router itself: 20 s upload, 20 s download (-R).
set -u
D=/home/egc/dev/r6400v2-wl-diag/mmio-20261203; R=$D/r6v2.sh; L=traffic-2g11-20; LOG=$D/run-$L.log; STA=<client MAC>
M="ssh -i $HOME/.ssh/openwrt_x86_ed25519 -o IdentitiesOnly=yes -o ConnectTimeout=5 root@192.168.0.8"
f(){ grep -v -E '^(DD-WRT|Release|Board)'; }
date > $LOG
$R 'export PATH=/tmp/wlbin:$PATH; wl -i eth1 bss down; wl -i eth1 down; wl -i eth1 chanspec 11; wl -i eth1 up; wl -i eth1 ssid test-ap; wl -i eth1 bss up; brctl addif br0 eth1 2>/dev/null; brctl show br0 | grep -c eth1; wl -i eth1 chanspec; pidof iperf3 || iperf3 -s -D; sleep 1; pidof iperf3' 2>&1 | f >> $LOG
printf 'ctrl_interface=/var/run/wpa_supplicant_sta0\nnetwork={\n ssid="test-ap"\n key_mgmt=NONE\n}\n' | timeout 20 $M "cat > /tmp/sta-tr.conf"
timeout 60 $M "iw dev sta0 info >/dev/null 2>&1 || { iw phy phy0 interface add sta0 type managed; ip link set sta0 address $STA; ip link set sta0 up; }; kill \$(cat /tmp/sta0.pid 2>/dev/null) 2>/dev/null; sleep 1; ip addr flush dev sta0; ip addr add 192.168.1.250/24 dev sta0; /usr/sbin/wpa_supplicant -B -i sta0 -c /tmp/sta-tr.conf -P /tmp/sta0.pid >/dev/null; for i in \$(seq 1 40); do iw dev sta0 link | grep -q Connected && ping -c1 -W1 -I sta0 192.168.1.1 >/dev/null && { echo sta0 linked; iw dev sta0 link | grep -E 'signal|bitrate'; exit 0; }; sleep 1; done; echo sta0 NO LINK; exit 1" >> $LOG 2>&1 || { echo "no client link, see $LOG"; exit 1; }
$R 'insmod /tmp/wmt.ko autoarm=0 win_phys=0x08000000 win_phys_len=0x4000 fsr_info_fn7=0x8055de0c init_mm_addr=0x80564968 fifo_recs=2097152 poll_secs=10; echo rc trap=$?; dmesg | grep wl_mmio_trap | tail -3' 2>&1 | f >> $LOG
grep -q 'rc trap=0' $LOG || { echo "trap did not load, see $LOG"; exit 1; }
$R "dd if=/proc/wl_mmio_trap bs=28 2>/dev/null" > $D/$L.bin 2>> $D/reader-$L.err &
RD=$!; sleep 3
$R "C=/proc/wl_mmio_trap; echo 'mark $L' > \$C; echo on > \$C; echo 'mark idle' > \$C" 2>&1 | f >> $LOG; sleep 10
$R "echo 'mark upload' > /proc/wl_mmio_trap" 2>&1 | f >> $LOG
echo "upload:   $(timeout 40 $M 'iperf3 -c 192.168.1.1 -B 192.168.1.250 -t 20 | grep receiver')" >> $LOG
$R "echo 'mark idle2' > /proc/wl_mmio_trap" 2>&1 | f >> $LOG; sleep 10
$R "echo 'mark download' > /proc/wl_mmio_trap" 2>&1 | f >> $LOG
echo "download: $(timeout 40 $M 'iperf3 -c 192.168.1.1 -B 192.168.1.250 -t 20 -R | grep receiver')" >> $LOG
$R "C=/proc/wl_mmio_trap; echo 'mark idle3' > \$C; sleep 5; echo 'mark done' > \$C; echo off > \$C" 2>&1 | f >> $LOG
sleep 5
$R "killall dd 2>/dev/null; sleep 2; rmmod wl_mmio_trap; echo rc rmmod=\$?; dmesg | grep 'wl_mmio_trap: unloaded' | tail -1" 2>&1 | f >> $LOG
wait $RD 2>/dev/null
timeout 30 $M "kill \$(cat /tmp/sta0.pid) 2>/dev/null; iw dev sta0 del; rm -f /tmp/sta-tr.conf /tmp/sta0.pid" >> $LOG 2>&1
date >> $LOG; ls -l $D/$L.bin >> $LOG; cat $LOG
