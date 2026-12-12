# RNS850 USB Video Playback Chain — Decompilation Analysis

## Chain Overview

```
USB stick
  → io-usb (USB host)
  → vdev-medialaunch (enumeration)
  → fs-dos.so / fs-exfat.so (mount)
  → MMI3GMedia (HMI scan + UI)
  → mme / io-fs-media (media engine)
  → io-media-nvidia (graph)
  → NvElfLoader → NvDspCodecs.elf (DSP decode)
  → gf_writer → io-display (screen)
```

## Component Analysis

### 1. io-usb (98 KB)
**Path:** `/tmp/handoff/fw/efs_out/sbin/io-usb`
**Role:** USB host controller driver (EHCI/OHCI)
**Key strings:** Standard QNX USB stack messages
**Function:** Initializes USB host, enumerates devices, provides `/dev/io-usb`

### 2. vdev-medialaunch (124 KB)
**Path:** `/tmp/handoff/fw/ifs_out/mnt/ifs-root/usr/bin/vdev-medialaunch`
**Role:** USB mass storage enumerator
**Key behavior:** Reads `/etc/umass-enum.cfg`, launches filesystem mounts for USB devices
**Function:** Detects USB storage, triggers `devb-umass` or equivalent

### 3. fs-dos.so / fs-exfat.so
**Path:** `/lib/dll/fs-dos.so` (stock), `/lib/dll/fs-exfat.so` (patched)
**Role:** Filesystem modules for io-blk
**Function:** Mounts FAT/exFAT volumes under `/fs/usb*`
**Note:** exFAT requires the fixed driver to avoid the io-blk wedge

### 4. MMI3GMedia (8 MB)
**Path:** `/tmp/handoff/fw/ifs_out/mnt/ifs-root/usr/apps/MMI3GMedia`
**Role:** HMI media application
**Key threads:**
- `ExternalMediaPlayerWorkerThread_ExternalDriveControl`
- `USBPowerMonitorWorker_RemovableMediaDevCtrl`
- `VWDWorkerThread_VideoManagementDevCtrl`
- `DisplayManagementDevCtrlWorkerThread`
**Function:** Scans mounted media, presents file browser, sends play requests to media engine
**Strings:** 82,083 total; references `libusbdi.so.2`, display management

### 5. io-fs-media
**Path:** `/sbin/io-fs-media`
**Role:** Media filesystem interface
**Function:** Provides media-aware filesystem access, metadata extraction

### 6. io-media-nvidia (3.2 MB)
**Path:** `/tmp/handoff/fw/efs_out/sbin/io-media-nvidia`
**Role:** Media graph orchestrator
**Existing decomp:** `/tmp/handoff/core/decomp/io-media-nvidia.c` (5.7 MB)
**Key functions:**
- `MmCreateGraph`, `MmFinalizeGraph`, `MmSetGraphParams`
- Graph types: `mediafs_2wire`, `a2dp_player`, `nv_dsp`, `dvdnavigator`
- Calls `NvElfLoader -f /etc/NvDspCodecs.elf` to load DSP firmware
**Config:** `/etc/iom.cfg` — thread priorities, prefetch, graph options
**Function:** Builds media processing graph, routes data to DSP for decode

### 7. NvElfLoader (29 KB)
**Path:** `/tmp/handoff/fw/ifs_out/mnt/ifs-root/sbin/NvElfLoader`
**Role:** DSP firmware loader
**Existing decomp:** `/tmp/handoff/core/decomp/NvElfLoader.c` (31 KB)
**Key behavior:**
- Loads ELF or raw image to TI DM642 DSP
- Writes completion marker to `/dev/shmem/nvdsploader.finished`
- Extracts COFF from ELF if needed
- Default file: `NvDSP-DMA.out`, overridden to `NvDspCodecs.elf`
**Function:** Boots DSP and downloads codec firmware

### 8. NvDspCodecs.elf (2.8 MB)
**Path:** `/tmp/handoff/fw/efs_out/etc/NvDspCodecs.elf`
**Role:** C64x DSP codec library
**Architecture:** TI C64x little-endian
**Disassembly:** `/workspace/artifacts/NvDspCodecs_full.asm` (7,698 instructions + 2,077 strings)
**Key limits:**
- `width < 720` assertion (`NvMixer_Video.c:479`)
- 8-byte alignment checks (`videoC6x.c`)
- `onChipSize > 2048`
- `numFrmBufs >= 2 && numFrmBufs <= 10`
**Codecs:** H264_BP, H264_MP, MPEG2, MPEG4, MP3, SBC
**Function:** Decodes video/audio frames on DSP

### 9. io-display (46 KB)
**Path:** `/tmp/handoff/fw/ifs_out/mnt/ifs-root/usr/sbin/io-display`
**Role:** Display output driver
**Key strings:**
- `io-display load hook`
- `/etc/system/config/display.conf`
- Resolution/refresh checks
**Function:** Receives decoded frames via `gf_writer`, outputs to screen
**Config:** `layermanagerV2_nvidia.cfg`

## Data Flow

1. **USB insert** → `io-usb` detects device → `vdev-medialaunch` enumerates
2. **Mount** → `fs-dos.so`/`fs-exfat.so` mounts volume at `/fs/usb*`
3. **Scan** → `MMI3GMedia` walks directory, builds media list via `mme`
4. **Play request** → `MMI3GMedia` sends to `io-media-nvidia`
5. **Graph build** → `io-media-nvidia` creates graph, calls `NvElfLoader`
6. **DSP load** → `NvElfLoader` downloads `NvDspCodecs.elf` to DM642
7. **Decode** → DSP decodes frames (limited to width < 720)
8. **Display** → `gf_writer` sends frames to `io-display` → screen

## Width Limit Location

The hard limit is inside `NvDspCodecs.elf`:
```
Assertion failed, (width < 720), file NvMixer_Video.c, line 479
```
To raise to 900, patch the comparison immediate and the assertion string, then reload via `NvElfLoader`.

## Files for Further Decompilation

| Binary | Size | Decomp Status |
|--------|------|---------------|
| MMI3GMedia | 8 MB | Strings only (needs Ghidra SH4) |
| io-media-nvidia | 3.2 MB | Full Ghidra decomp exists |
| NvDspCodecs.elf | 2.8 MB | Capstone disasm + strings |
| NvElfLoader | 29 KB | Full Ghidra decomp exists |
| io-usb | 98 KB | Strings only |
| vdev-medialaunch | 124 KB | Strings only |
| io-display | 46 KB | Strings only |
