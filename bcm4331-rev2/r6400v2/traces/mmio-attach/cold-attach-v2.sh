#!/bin/sh
# R6400 v2 (OTP) BCM4331 (eth1, 0001:01:00.0, BAR0 0x08000000, 16 KiB): one COLD MMIO capture with wl's attach traced
# (wl-mmio-trap 4-4-arm README, "The attach"), then as cold.sh: ap 1 [bw_cap 2g 3] chanspec, up, 10 s, ssid,
# bss up, 10 s (beaconing).
# usage: cold-attach.sh <chanspec>   e.g. 6, 1, 11, 6l, 1l, 11u
# BEFORE: mv /tmp/.startmon /tmp/.startmon.capture-off on the router (see cold.sh).
# The trap loads first with autoarm=1 poll_ms=0 and waits in the background for wl's mapping of the window;
# wl loads after it. The console is muted meanwhile: the "is mapped at" line at 115200 Bd would cost ~7 ms
# untraced. The first ~80 ms of the probe (chip id, core scan) are not caught (RT-AC56U, same build).
set -u
# 2026-12-03: aleferri's cold-attach.sh (b43-next#72, 13:22) for the R6400 v2; only D, R and these comments differ.
CS=$1; D=/home/egc/dev/r6400v2-wl-diag/mmio-20261203; R=$D/r6v2.sh; IF=eth1; WIN=0x08000000; SSID=test-ap
case "$CS" in *l|*u) LBL=attach-2g$CS-40; BWC="echo 'mark bwcap' > \$C; wl -i $IF bw_cap 2g 3; echo rc bwcap=\$?;";; *) LBL=attach-2g$CS-20; BWC=;; esac
date > $D/run-$LBL.log
$R "[ -f /tmp/.startmon ] && { echo startmon still ON - abort; exit 1; }; killall nas wland 2>/dev/null; sleep 1; ifconfig eth1 down; ifconfig eth2 down; brctl delif br0 eth1 2>/dev/null; brctl delif br0 eth2 2>/dev/null; rmmod wl_mmio_trap 2>/dev/null; rmmod wl; echo rc rmmod=\$?; sleep 2; cat /proc/sys/kernel/printk > /tmp/printk.save; echo 1 > /proc/sys/kernel/printk; ( insmod /tmp/wmt.ko autoarm=1 poll_ms=0 poll_secs=120 win_phys=$WIN win_phys_len=0x4000 fsr_info_fn7=0x8055de0c init_mm_addr=0x80564968 fifo_recs=2097152; echo rc trap=\$? ) > /tmp/wmt.log 2>&1 < /dev/null & for i in 1 2 3 4 5 6 7 8 9 10; do [ -e /proc/wl_mmio_trap ] && break; sleep 1; done; [ -e /proc/wl_mmio_trap ] && echo trap waiting || echo trap not waiting" >> $D/run-$LBL.log 2>&1
grep -q 'trap waiting' $D/run-$LBL.log || { echo "trap is not waiting, see run-$LBL.log"; exit 1; }
$R "dd if=/proc/wl_mmio_trap bs=28 2>/dev/null" > $D/$LBL.bin 2>> $D/reader-$LBL.err &
RD=$!
sleep 3
$R "export PATH=/tmp/wlbin:\$PATH; C=/proc/wl_mmio_trap; echo 'mark $LBL' > \$C; echo 'mark attach' > \$C; insmod /lib/modules/4.4.302-rt232-st78/wl.ko; echo rc wl=\$?; for i in 1 2 3 4 5; do grep -q 'rc trap=' /tmp/wmt.log && break; sleep 1; done; cat /tmp/wmt.log; cat /tmp/printk.save > /proc/sys/kernel/printk; dmesg | grep wl_mmio_trap | tail -4; sleep 3; echo on > \$C; echo 'mark ap' > \$C; wl -i $IF ap 1; echo rc ap=\$?; $BWC echo 'mark chanspec' > \$C; wl -i $IF chanspec $CS; echo rc ch=\$?; echo 'mark up' > \$C; wl -i $IF up; echo rc up=\$?; sleep 10; echo 'mark ssid' > \$C; wl -i $IF ssid $SSID; echo rc ssid=\$?; echo 'mark bss-up' > \$C; wl -i $IF bss up; echo rc bss=\$?; sleep 10; echo \"on: \$(wl -i $IF chanspec)\"; echo 'mark beaconing' > \$C; echo off > \$C; echo 'mark done' > \$C; wl -i $IF bss down; wl -i $IF down; ifconfig $IF down; echo radio down; echo \"nas running: [\$(pidof nas)]\"" >> $D/run-$LBL.log 2>&1
sleep 8
$R "killall dd 2>/dev/null; sleep 2; rmmod wl_mmio_trap; echo rc rmmod=\$?; dmesg | grep 'wl_mmio_trap: unloaded' | tail -1" >> $D/run-$LBL.log 2>&1
wait $RD 2>/dev/null
date >> $D/run-$LBL.log; ls -l $D/$LBL.bin >> $D/run-$LBL.log
