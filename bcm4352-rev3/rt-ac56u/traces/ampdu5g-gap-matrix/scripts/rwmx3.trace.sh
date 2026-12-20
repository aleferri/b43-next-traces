# rwmx3.trace.sh (TRACE, 2026-12-20): regwatch in the pc7b reproducer with krxs23 (GHIST with full TSF for up to 400 gaps): 4 groups x 4 s,
# every group with FRAMELEN 0x418, RX DMA status 0x230 and the RX FIFO count 0x40A, so each ~30 ms host-side gap can be read on the chip:
# does FRAMELEN climb during it (the PC's retries received but neither ACKed nor pushed) or stay flat (nothing heard)?
for g in "0x418 0x230 0x40A 0x41A" "0x418 0x230 0x40A 0x41C 0x404 0x406 0x408" "0x418 0x230 0x40A 0x41A" "0x418 0x230 0x40A 0x926 0x40C 0x40E"; do
	echo "== group $g"
	echo "4000000 $g" > $D/regwatch
	while true; do c=$(cat $D/regwatch); [ -z "$c" ] && break; echo "$c"; done
done
