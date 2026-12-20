# rwmx2.trace.sh (TRACE, 2026-12-20; the pc7 reproducer, 5 Mbit/s upload at fixed 6 Mbit/s, ~20 % header-only): regwatch groups, 4 s each,
# each with the RX DMA status (0x230: descriptor pointer, moves on every push; 0x232 its state) and FRAMELEN as anchors, so the pushes,
# the pauses and the header-only pushes can be found in the change log and lined up with the driver's mac_time (krxs18: absolute t0)
for g in "0x230 0x418 0x41A 0x40A" "0x230 0x418 0x404 0x406 0x408 0x40C 0x40E 0x41C" "0x230 0x418 0x232 0x234 0x926"; do
	echo "== group $g"
	echo "4000000 $g" > $D/regwatch
	while true; do c=$(cat $D/regwatch); [ -z "$c" ] && break; echo "$c"; done
done
