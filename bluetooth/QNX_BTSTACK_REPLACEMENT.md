# RNS850 Bluetooth replacement: BTstack on QNX 6.3.2

Status: investigation and architecture baseline. No stock firmware module has been replaced and no on-unit action is authorized by this document.

## Source baselines

- BTstack upstream: https://github.com/bluekitchen/btstack
- Inspected upstream branch: master
- Inspected upstream commit: 80847419689c627717684551d3dde0e8c47299cf
- Closest upstream port: port/posix-h4 plus platform/posix (H4 UART transport and POSIX run loop). Upstream does not list a QNX port.
- RNS850 platform: QNX Neutrino 6.3.2, Renesas SH7785 / SH-4A little-endian.

BTstack's README states that its source is free for non-commercial use and requests a commercial licence for commercial use. Confirm intended distribution/use before redistributing a modified BTstack binary or source bundle.

## Confirmed RNS850 Bluetooth inventory

Firmware paths below are from the extracted EFS image.

| Component | Path | Confirmed role/evidence |
|---|---|---|
| PSS host process | /pss/pssbss/usr/bin/PSSBSSProcess | Loads PSS services from its -c list. |
| BSS service | /pss/pssbss/usr/lib/libbssservice.so | Depends on libpal_bt.so and libhcitransport.so; contains BSS GAP/HCI/profile command strings. |
| Bluetooth PAL | /pss/pssbss/usr/lib/libpal_bt.so | CSR chip init/configuration, reset, UART parameters and PSKEY strings. |
| BlueSDK HCI transport | /pss/pssbss/usr/lib/libhcitransport.so | Exports UARTTRAN_Init/Shutdown; strings identify the BlueSDK UART transport. |
| Media BT plugin | /pss/pssbss/usr/lib/iofs-mediabt.so | QNX io-fs-media plugin; exposes AVRCP player browsing, media attributes, now-playing and A2DP stream-channel operations. |
| Bluetooth controller | FPGA serial endpoint /dev/serfpga1 | pss.cfg selects this device. |
| Controller reset | /dev/sysregs/BtReset | pss.cfg specifies active FF, inactive 00. |

### Critical process ownership finding

PSSBSSProcess.sh launches one PSSBSSProcess with a service list containing HostAgent, MonitorService, IntegrityService, AliveService, AudioMatrixService, PhoneService, BSSService, NetAccessService, SIMService, DataService, DmlService, MediaService, MediaRMService, SAIPService, SAOPService, RmssService, RemoteCtrlService, TTYdevService, ModemService and DSIService. Killing PSSBSSProcess is not a Bluetooth-only operation. It would also terminate unrelated phone/modem/data/media services. The existing experimental btmedia.sh stop command must not be used as a production replacement strategy.

The stock BSS profile list in pss.cfg is:

RFCOMM,BTHS,FBUS_RFCOMM,FBUS_L2CAP,HFPGW,IrMC,SDAP,SAP,SPPCRD,SPPCRD_TERM,A2DP_SOURCE,A2DP,AVRCP

Other configuration evidence includes PBAP/FBUS/IRMC preferred service ordering, A2DP sink/source limits, AVRCP controller/target roles, CSR PCM settings, power-table settings and LMP feature disables. These are compatibility requirements to inventory before disabling the stock BSS stack.

## UART configuration: do not use the current experimental default

- pss.cfg: Bluetooth.UART_DEV=/dev/serfpga1
- pss.cfg: Bluetooth.UART_BAUDRATE=1800
- A public MMI3G hardware reference identifies the BT FPGA UART as 1,843,200 baud; it identifies serfpga2 as the GSM modem UART and serfpga3 as the iPod UART.
- Reset control is /dev/sysregs/BtReset.

The experimental btmedia.cfg default of 115200 is therefore not the known stock operating baud. The correct BTstack startup sequence still needs controller-state confirmation: CSR PSKEY configuration can change baud during chipset initialization, so distinguish initial boot baud from operational baud. Do not open the controller or issue reset/PSKEY writes based only on the experimental config.

QNX serial hardware flow control uses IHFLOW and OHFLOW; upstream POSIX UART code uses CRTSCTS, which is not portable to this QNX target.

## Existing BTstack experiment: confirmed defects

The CORE archive already contains:
- core/btbuild/btmedia.c
- core/btbuild/btstack_config.h
- core/btbuild/libbtstack_rns.a
- core/btbuild/btmedia

The executable and archive contain compiler identification strings for GCC 3.3.5 qnx-nto; the executable is a static QNX SH4-family ELF. It is not a Linux executable. Its SHA-256 is recorded in the working audit.

The current C source is a prototype, not a full stack replacement:
- a2dp_handler() checks for A2DP meta events but does not dispatch any A2DP subevents. It never records the negotiated codec configuration or stream state.
- SBC PCM is written to /HBpersistence/bt/pcm.raw; AAC payload is written to aac.raw. Neither callback routes audio into the RNS850 media graph/DSP.
- avrcp_tgt_handler() is a stub.
- AVRCP metadata is copied into fixed arrays without clamping to destination capacity or guaranteeing NUL termination.
- Cover-art handling lacks robust packet/length checks and does not yet provide a complete, validated download lifecycle.
- The program does not implement the PSS BSS GCF service interface, so it cannot transparently replace libbssservice.so for PhoneService or the HMI.
- The current startup script's process-kill approach is unsafe for whole-unit functionality.

The upstream A2DP sink example handles codec-configuration, stream-established, stream-started, suspended and released subevents, and initializes/reconfigures the decoder from the negotiated stream configuration. That event lifecycle should be used as the reference when repairing the RNS application.

## QNX build/port issues already present in logs

- platform/posix/btstack_run_loop_posix.c: sys/errno.h include failure; use the QNX-supported errno.h include.
- platform/posix/btstack_uart_posix.c: CRTSCTS undefined; map hardware flow control to QNX IHFLOW|OHFLOW.
- PBAP header compile needs yxml.h; include the BTstack third-party yxml source/include path or disable PBAP only if it is deliberately out of scope.
- GOEP/L2CAP build guard reports that ENABLE_GOEP_L2CAP requires ENABLE_L2CAP_ENHANCED_RETRANSMISSION_MODE; ensure one authoritative btstack_config.h is used by every translation unit.
- Build using the user's QNX 6.3.2 compiler/headers/libraries, not the Linux SH4 cross toolchain. Keep SH4/SH4A ABI flags consistent with installed QNX libraries.

## Replacement architecture

The replacement must be split into layers; do not substitute a single btmedia process for the complete OEM Bluetooth stack.

1. Controller/transport layer
   - BTstack H4 over /dev/serfpga1.
   - QNX-specific UART implementation or a carefully isolated QNX patch to the POSIX UART driver.
   - QNX run loop based on supported select/pipe/pthread/clock primitives; validate against QNX 6.3.2 headers.
   - Explicit UART ownership/lockout so stock BlueSDK and BTstack never drive the controller simultaneously.
   - CSR init must preserve OEM PSKEY configuration, reset polarity, controller address, PCM routing, flow control, power table and LMP feature settings.

2. BTstack profile services
   - Implement and test required Classic profiles: GAP/SDP, RFCOMM, HFP, PBAP, A2DP source/sink as required, AVRCP controller/target including browsing and cover art, and any additional profiles actually used by the vehicle.
   - Compare BTstack capabilities against the full PSS service list. SAP, FBUS, IrMC, proprietary BTHS/HFPGW and SPPCRD behaviour must not be silently declared compatible. Decide whether each is replaced, bridged, or intentionally retired.
   - Persist link keys and profile state under a dedicated /HBpersistence/btstack directory with atomic writes and migration/rollback.

3. PSS compatibility layer
   - Keep PSSBSSProcess and unrelated services alive.
   - Reverse engineer the BSS GCF command/event contract from libbssservice.so, pss.cfg, the BSD definitions and iofs-mediabt.so.
   - Implement a BTstack-backed adapter for the BSS API, or replace the media plugin with a compatible QNX resource-manager plugin. The chosen boundary must preserve HMI discovery, pairing, phone state, contacts, calls and media browsing as required.
   - Do not remove BSSService from the PSS service list until dependent services have been mapped and the replacement adapter passes parity tests.

4. Audio/media integration
   - Replace raw-file PCM/AAC sinks with a real RNS850 audio path.
   - Reconstruct and use the existing a2dp_player/MME/AOI/DSP path where possible; validate sample rate, channel count, buffer sizes, latency, underrun recovery and volume/mute integration.
   - AAC must have a real decoder/output path or must not be advertised in the A2DP endpoint.

5. Deployment and rollback
   - Stage the new stack under a separate directory and start it in diagnostic mode first.
   - Add preflight checks for QNX ABI, UART availability, reset node, configuration, profile services and existing PSS processes.
   - Keep stock binaries and startup scripts intact. Switch ownership only after a controlled maintenance-mode test; provide an immediate rollback that restores stock BSS startup and UART ownership.

## Work plan and acceptance gates

### Gate A — source and ABI baseline
- Pin BTstack commit and source manifest.
- Compare the existing static archive's object list, compiler strings, symbols and config against the pinned upstream source.
- Identify all QNX-specific local changes in the existing archive/build logs.
- Obtain a QNX environment report from the actual QNX machine (compiler target, headers, libraries, qcc -V variants and relevant termios macros).

### Gate B — QNX H4 transport
- Build the UART/run-loop port with QNX 6.3.2.
- Unit-test termios raw mode, 8N1, hardware flow control, partial reads/writes, EINTR/EAGAIN, close/reopen and 1,843,200-baud support.
- Use a passive/diagnostic HCI capture before allowing BTstack to reset or configure the CSR controller.

### Gate C — controller and core profiles
- Validate HCI reset/version/address/features, SDP inquiry, pairing, authentication, link-key persistence, RFCOMM and reconnect.
- Compare controller PSKEYs and link policy with stock configuration.

### Gate D — profile and PSS parity
- Build a per-service compatibility matrix for all PSS Bluetooth services.
- Demonstrate phone calls, contacts, media browsing, A2DP, AVRCP, cover art and steering-wheel/HMI control where supported.
- Preserve non-Bluetooth PSS services throughout.

### Gate E — audio and deployment
- Demonstrate clean PCM output through the real RNS850 media graph.
- Stress-test stream start/stop, suspend/resume, track changes, reconnects, metadata and cover-art.
- Deploy only with tested rollback.

## Immediate next implementation tasks

1. Reconstruct the current BTstack build from the pinned upstream source and match it to libbtstack_rns.a.
2. Produce the QNX UART patch (errno.h, QNX flow-control flags, baud handling) and compile it with the user's QNX environment.
3. Repair the A2DP event lifecycle and metadata bounds in btmedia.c.
4. Reverse engineer BSS GCF service messages and iofs-mediabt.so interactions before touching PSS startup.
5. Replace raw file audio sinks with the MME/AOI/DSP stream path.

No changes to stock firmware binaries, PSS startup, UART ownership, or controller PSKEYs are part of this baseline commit.
