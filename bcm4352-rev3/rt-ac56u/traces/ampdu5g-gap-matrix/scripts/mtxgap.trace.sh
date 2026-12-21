# mtxgap.trace.sh (TRACE, 2026-12-20; krxs25 pdtrace gap mode; the pc7b reproducer with a long upload, DUR 240): the full MMIO matrix
# at the first frame after >= 15 ms of FRAMELEN (0x418) silence: per address RA in 0x400-0x7FE and 0x800-0x9FE one history capture
# of 600 rows (300 before the trigger, 300 after; columns: row, TSF low, phydebug, RA, FRAMELEN; changes only), and the driver's
# header-only count (rxpoison_n) before and 100 ms after, so each capture is tagged good or header-only. Skipped: 0x7CA (never read)
# and the side-effect set (0x422 0x432 0x518-0x51E 0x540 0x542 0x560 0x562).
sleep 2
P=/sys/module/b43_next/parameters/rxpoison_n
for a in $(seq $((0x400)) 2 $((0x7FE))) $(seq $((0x800)) 2 $((0x9FE))); do
	h=$(printf 0x%03X $a)
	case $h in 0x7CA|0x422|0x432|0x518|0x51A|0x51C|0x51E|0x540|0x542|0x560|0x562) continue;; esac
	p0=$(cat $P)
	echo "600 0x10003A98 $h 0x418" > $D/pdtrace 2>/dev/null
	usleep 100000
	p1=$(cat $P)
	echo "== cap $h pois $p0 $p1"
	cat $D/pdtrace
done
echo "== end"
