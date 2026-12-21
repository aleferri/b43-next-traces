#!/bin/sh
# measure-ddwrt.sh (on the RT-AC56U under DD-WRT, in /tmp): black-box read-backs of the BCM4352 (corerev 42, eth2,
# 0002:01:00.0) under DD-WRT's own wl 7.14.164.18 and its ucode, for the Revèrbd corerev 42 model (gaps 2-4 of the
# corerev 42 survey). Read-only on the chip: /tmp/mmiosample never writes the BAR and refuses MMIO 0x7ca and the SHM
# ports. Output in /tmp/cr42/. The radio is brought up as a bare open AP on 36/20 here and taken down only after every
# sampler has exited (a BAR read while the core is in reset hangs the SoC).
#   PHASES: m0 matrix idle, w1 watch with the phone scanning (RX, probe responses), mw1 matrix while it scans, w2 watch with
#   broadcast pings and the phone joining (queued TX), mw2 matrix during that, r rxhdr (RX headers of FIFO 0), m1 matrix with
#   traffic, m2 matrix idle again. The user (2026-12-20): take everything, full matrices as usual (before, during, after), for
#   b43-next-traces: so also wl's own state (revinfo, status, counters, curpower, chanspec, ampdu / bss / rssi dumps) and dmesg
#   at the start, after the traffic and at the end (no key iovars, no nvram secrets).
set -u
O=/tmp/cr42; S=/tmp/mmiosample; IF=eth2; DEV=0002:01:00.0; SSID=cr42-test
mkdir -p $O
exec > $O/measure.log 2>&1
set -x
date
[ "$(basename $(readlink -f /sys/class/net/$IF/device))" = $DEV ] || { echo "FATAL $IF is not $DEV"; echo MEASURE-DONE; exit 1; }
[ -r /dev/mem ] || { echo "FATAL no /dev/mem under DD-WRT"; echo MEASURE-DONE; exit 1; }
BAR=$(awk 'NR==1{print $1}' /sys/bus/pci/devices/$DEV/resource)
echo "BAR0 $BAR"
export PCICFG=/sys/bus/pci/devices/$DEV/config WIN=0x18001000
wl -i $IF ver
nvram get wan_proto
wl -i $IF down
wl -i $IF radio on
wl -i $IF ap 1
wl -i $IF chanspec 36/20
wl -i $IF up
sleep 3
wl -i $IF ssid $SSID
ifconfig $IF 192.168.77.1 netmask 255.255.255.0 up
sleep 10
wl -i $IF bss; wl -i $IF chanspec; wl -i $IF radio
# this wl has no 'isup': the BSS state instead (the job's nvram keeps the radios disabled at boot, hence 'radio on' above)
case "$(wl -i $IF bss)" in 1|up) ;; *) echo "FATAL $IF not up"; echo MEASURE-DONE; exit 1;; esac
W=0x920,0x40a,0x6a0,0x6a2,0x6a4,0x6a6,0x6a8,0x6aa,0x6ac,0xa40
wlstate() { for c in revinfo status counters curpower chanspec rate "dump ampdu" "dump bssinfo" assoclist "dump rssi" "dump wme"; do echo "== wl $c"; wl -i $IF $c 2>&1 | sed -E 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/(mac)/g'; done; echo "== dmesg"; dmesg | tail -200 | sed -E 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/(mac)/g'; }
wlstate > $O/wl-start.txt 2>&1
# m0: three full passes, idle
$S $BAR 3 matrix > $O/m0.txt; echo "m0 rc $?"
# w1: 20 s, the phone scans (the PC side starts it on "mark w1")
echo "mark w1 $(date +%s)" > $O/mark
$S $BAR 20 watch $W > $O/w1.txt; echo "w1 rc $?"
# mw1: ten full passes while the phone still scans
echo "mark mw1 $(date +%s)" > $O/mark
$S $BAR 10 matrix > $O/mw1.txt; echo "mw1 rc $?"
# w2: 20 s of broadcast pings (queued BCMC frames) while the phone joins
(ping -b -i 0.05 -c 1200 192.168.77.255 || ping -i 0.05 -c 1200 192.168.77.255) > /dev/null 2>&1 &
PING=$!
echo "mark w2 $(date +%s)" > $O/mark
$S $BAR 20 watch $W > $O/w2.txt; echo "w2 rc $?"
# mw2: ten full passes during the pings and the join
echo "mark mw2 $(date +%s)" > $O/mark
$S $BAR 10 matrix > $O/mw2.txt; echo "mw2 rc $?"
# r: 10 s of RX headers (FIFO 0) with the phone still around
echo "mark r $(date +%s)" > $O/mark
$S $BAR 10 rxhdr 0 > $O/r.txt; echo "r rc $?"
# m1: three passes with the pings still running
$S $BAR 3 matrix > $O/m1.txt; echo "m1 rc $?"
wlstate > $O/wl-traffic.txt 2>&1
kill $PING 2>/dev/null; killall ping 2>/dev/null; wait $PING 2>/dev/null
echo "mark idle $(date +%s)" > $O/mark
sleep 3
$S $BAR 3 matrix > $O/m2.txt; echo "m2 rc $?"
wlstate > $O/wl-end.txt 2>&1
# every sampler has exited: the radio may go down now
wl -i $IF ssid ""
wl -i $IF down
echo "mark done $(date +%s)" > $O/mark
date
echo MEASURE-DONE
