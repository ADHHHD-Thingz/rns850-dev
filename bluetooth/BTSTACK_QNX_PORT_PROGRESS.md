# RNS850 BTstack QNX port — progress

Date: 2026-12-13

## Upstream checkout
- Repository: https://github.com/bluekitchen/btstack
- Pinned commit: `80847419689c627717684551d3dde0e8c47299cf`
- A GitHub Actions workflow on this branch fetches that exact commit and uploads a temporary source artifact, including shallow Git metadata.
- A local shallow checkout was reconstructed and verified at that commit.
- No maintained QNX port was found in the upstream tree; the RNS850 port adapts BTstack's POSIX H4 UART/run-loop.

## Verified integration work
- Added a minimal Classic A2DP Sink (SBC) + AVRCP Controller application source.
- Added an RTP v2 / A2DP SBC payload parser; 8 unit assertions and 500,000 ASan/UBSan fuzz inputs passed.
- Added persistent BTstack link-key storage through the POSIX TLV backend.
- Removed the upstream example's BlueKitchen Device ID SDP record and unsupported AVRCP Target advertisement.
- New SSP numeric confirmation is not auto-accepted; an OEM HMI approval bridge is still required.
- AAC is not advertised; WMS audio output is not yet implemented.

## Verified UART mapping
The stock config's `Bluetooth.UART_BAUDRATE=1800` is a PAL selector, not 1.8 Mbit/s:
- `libpal_bt.so` maps 1800 to speed index 16.
- `libpal_core.so` maps index 16 to little-endian `0x001c2000` = **1,843,200 bit/s**.
- BTstack settings: initial 115200, operational 1843200, hardware flow control enabled, `/dev/serfpga1`.
- QNX patch uses raw numeric `speed_t` under `__QNXNTO__`, prefers `IHFLOW|OHFLOW`, and verifies the applied rate with `tcgetattr`.

## PSS handover
- Confirmed `mmi3g-srv-starter.cfg` launches `/usr/bin/PSSBSSProcess.sh`; `efs_symlinks.cfg` maps it to the EFS launcher.
- Staged alternate launcher removes only `BSSService` from all four PSS service lists; a copied config removes it from two HostAgent registration lists.
- The start script never kills the shared PSS process and refuses unless the active command line proves the alternate config is in use and BSSService is absent.
- EFS staging installer preserves a byte-for-byte stock launcher backup.
- This handover has not been run on the vehicle.

## Build status
- Host compile/link smoke build passes.
- QNX-specific source branches compile with a host mock of QNX termios flags.
- Patcher dry-run/application passes on a fresh worktree at the pinned commit.
- Actual QNX 6.3.2 build and live UART/controller test remain pending the user's local QNX SDK report.

## WMS audio investigation
- Found `MediaStreamOut_*` APIs in `libtools_common.so` and lower-level `StarRec_PAL_AudioOut_*` APIs in `libpal_audio.so`.
- Decompiled queue behavior for `MediaStreamOut_Write`; caller-side options and WMS PCM format are still unknown.
- Ghidra full auto-analysis of the large stripped `libbssservice.so` did not complete in the available analysis window. No guessed WMS arguments have been added.

The complete local source/diagnostic bundle is available in the current ChatGPT conversation. This branch currently stores the pinned-source fetch workflow and progress notes; it is not yet a complete code import.
