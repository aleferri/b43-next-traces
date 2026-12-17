# Station on 2.4 GHz, channel 6, 20 MHz

- Captured on 2026-12-16: driver load, scan, join, upload, download and idle.
- The AP reported channel 6 at 20 MHz during the capture.
- The last chanspec write (SHM 0xa0) of the `sta` phase and of the `upload` phase is 0x1006.
- `boot` and `sta` also hold the scan of the other channels.
- The device README describes the capture method, the phases and the redaction.
