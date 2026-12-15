# Askey RTV1907 (Fastweb FASTGate): `efw-monitor-dbg` trace of the BCM43664 firmware over DFS chanspecs at 20 MHz

Another run of `capture_efw_ap.sh`, cut and named as `../efw-sweep`: one
trace, `seq` 0 to 0xb6743, no record dropped. `00` also has the firmware's
boot, and `02` runs to the end of the trace.

| file | `seq` | chanspec | written at |
|---|---|---|---|
| `00-ch52-bw20` | 0x0 - 0x5526f | 0xd034 | 0x1344 |
| `01-ch56-bw20` | 0x55270 - 0xa216e | 0xd038 | 0x56310 |
| `02-ch60-bw20` | 0xa216f - 0xb6743 | 0xd03c | 0xa320f |
