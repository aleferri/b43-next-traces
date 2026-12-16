# Station on 5 GHz, channel 149, 80 MHz

- Captured on 2026-12-15: driver load, scan, join, upload, download and idle.
- The AP reported channel 149 at 80 MHz during the capture.
- The last chanspec write (SHM 0xa0) of the `sta` phase and of the `upload` phase is 0xe09b.
- `boot` and `sta` also hold the scan of the other channels.
- The device README describes the capture method, the phases and the redaction.
