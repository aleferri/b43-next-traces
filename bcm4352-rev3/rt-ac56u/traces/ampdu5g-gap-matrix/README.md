# RT-AC56U BCM4352: 784.2 and the open ucode at an upload's gaps, register matrices and change logs

The RT-AC56U's 5 GHz radio is a **BCM4352**, chip rev 3 (package 1, PCI 14e4:4360). It has an 802.11 core rev 42 and
an AC-PHY. It is PCIe 0001:01:00.0 under OpenWrt. These captures compare two microcodes on it, both under b43-next:

- **784.2** (`784` in the file names): `ucode42.fw`, cut with b43-fwcutter from wl 6.30.163.46.
- **The open ucode's release** (`rel87n`): `ucode42.fw` md5 d6d03e53..., aleferri/b43-next#18.

They were taken on 2026-12-20 for the open ucode's receive gaps. In this setting a station's upload stalls for ~30 ms
at a time under the open ucode, and a share of the frames reaches the host as header-only pushes.

## Setup

- OpenWrt on the router. The driver is a b43-next debug build: main plus test-only debugfs files and module parameters.
  `pdtrace` gained a gap trigger and `regwatch` a change log with an absolute TSF; neither is in b43-next.
- The radio is an AP on ch 36. A PC station associates with it, fixed to 6 Mbit/s legacy. It uploads 5 Mbit/s of UDP
  and sends 1536-byte pings.
- The scripts in `scripts/` are the capture definitions, run on the router. The harness that loads the module, starts
  the traffic and switches the microcode is not included.

## Files

### `mtxN-UCODE-K.trace`: gap-triggered register matrices (`scripts/mtxgap.trace.sh`)

`pdtrace` history captures, one per register:

- The addresses are MMIO 0x400-0x7FE and 0x800-0x9FE.
- Each capture has 600 rows: 300 before the trigger and 300 after.
- The trigger is the first change of FRAMELEN (SPR 0x00C, MMIO 0x418) after at least 15 ms without one. That is the
  first frame after a gap.
- Each capture starts with `== cap ADDR pois P0 P1`: the driver's count of header-only pushes before the capture and
  after it.
- Then `trig T n N`. T is 1 when the trigger fired, 0 when it timed out and sampled anyway.
- Then the rows, `index  tsf-low  phydebug  RA  FRAMELEN`. RA is the captured register. A row is printed only when
  something changes.

The script meant to wait 100 ms between the capture and the second count. The router's shell has no `usleep`, so P1
was read right after the capture; the shell's error lines are removed from these files.

Never captured:

- MMIO 0x7CA (SPR 0x1E5, the key data port);
- the side-effect set 0x422, 0x432, 0x518-0x51E, 0x540, 0x542, 0x560, 0x562.

`mtx1-*` are partial runs, 287 and 158 registers. `mtx2`-`mtx4` cover all 752. There is no 784.2 run of `mtx4`.

### `rwN-UCODE-K.trace`: register change logs (`scripts/rwmx2.trace.sh` for `rw2`, `scripts/rwmx3.trace.sh` for `rw3`, `rw4`)

`regwatch` polls a group of registers for 4 s and logs every change. `== group R1 R2 ...` heads a group. Then
`regwatch events E passes P gaps G t0 T`, where T is the absolute TSF at the start. Then the rows, `dt reg value`, dt
in us from t0. Every group carries:

- FRAMELEN (0x418);
- the RX DMA status (0x230; its descriptor pointer moves on every push);
- in `rw3` and `rw4`, the RX FIFO count (0x40A).

So the pushes, the pauses and the header-only pushes can be lined up with the driver's mac_time. `rw2b` and `rw3b`
repeat `rw2` and `rw3`. Some runs (`rw2b-rel87n-1`, `rw3b-rel87n-1`) logged only a few thousand events.

The names say which microcode the capture ran under: `784` or `rel87n`. The last number is the run.

MAC addresses are redacted as `xxxx`: the values of MMIO 0x5CA-0x5DA (SPR 0x0E5-0x0ED, the template modification values,
which carry a frame's addresses). No shared memory is read.
