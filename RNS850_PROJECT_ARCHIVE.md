# RNS850 Project Archive — 2026-12-12

Permanent reference for the Volkswagen RNS850 (Touareg) firmware reverse-engineering and enhancement project.

## System Overview

- **Unit:** VW RNS850 (Touareg) = Harman HN+ / MMI3G+
- **OS:** QNX Neutrino 6.3.2
- **CPU:** Renesas SH7785 (SH-4A, little-endian)
- **DSP:** TI DM642
- **Deploy method:** copie_scr.sh XOR-encoded SD card overlay (phone-only workflow, no PC flashing)

## Current Package State (rns850_unit_v5)

**Active in overlay (per-boot via copie_scr):**
- Audio codecs: FLAC, Opus, ALAC, Vorbis
- exFAT driver: FIXED read-only (`fs-exfat-fixed.so`)
- Offline metadata: `mme_tagindex`
- Bluetooth media: `btmedia` (on-demand)

**Not active:**
- NTFS (same io-blk bug as old exFAT; not rebuilt)
- 720p video (requires permanent flash of srv-starter.cfg)

**Known issue:** Media can wedge on AUX if the exFAT USB driver hits an ABI edge case. Fix: pull SD + power-cycle. Driver is read-only and cannot corrupt the card.

## Key Technical Findings

### exFAT Driver Fix
- Root cause of USB wedge: `qnx_read` left io-blk `req +0x10` (`req.info`) NULL; io-blk's read function derefs `devobj`.
- Fix: set `req.info = devobj` (binary: `mov.l r4,@(16,r5)`).
- All write/create/remove vnode ops return `EROFS`.
- MD5 of fixed binary: `bafdad6341f8c4d3a8b238a089a0ee9a`

### io-blk Vnode ABI (from fs-dos.so RE)
- fsys context: `+0x20` → block-device object, `+0x234` → superblock
- block-device: `+0x64` → ops table; `ops+0x0c` = read function
- vnode: `+0x28` = file size (u64), `+0x7c→+0x10` = fs-private node
- Read signature: `read(vnode, {u64 offset; u32 nbytes}, u32 *out_nbytes, buf)`

### Media Persistence (AUX issue)
- Media source preference lives in:
  - `/mnt/efs-persist/EarlyPersistencyFiles/generalPersistencyData_MMEPlayerPresCtrl`
  - `/mnt/efs-persist/EarlyPersistencyFiles/generalPersistencyData_Medialist`
- These files contain track history and last-device MAC, not a plain-text source enum.
- Clearing them forces a clean media source selection on next boot.
- Package remnants previously found and removed:
  - `/mnt/efs-persist/PATCHED_mmi3g-srv-starter.cfg`
  - `/mnt/efs-persist/backup_srv-starter.cfg`

### F3S Flash Filesystem
- Stock QNX FFS3 (F3S_VER=3, Feb 2010).
- Extent resolver: `f3s_extptr_basic` builds a 32-byte search head; logical unit at `head+0x14`.
- Inner L→P lookup at `0x8048ce0` (still to fully trace).
- Reader exists (`f3s_reader.py`); writer is incomplete.

### copie_scr.sh Encoding
- PRNG-based XOR, seed `0x001be3ac`.
- First PRNG call is discarded.
- Symmetric encode/decode.
- File must be named exactly `copie_scr.sh` in SD root.
- Launcher only triggers on card insertion into a running unit.

## Deployment

1. Format SD card as FAT32.
2. Place XOR-encoded `copie_scr.sh` + `run.sh` in root.
3. Boot unit fully (~3 minutes).
4. Insert card.
5. Script runs; `DONE.txt` appears when finished.

## Key Paths on Unit

| Path | Purpose |
|------|---------|
| `/mnt/efs-persist` | Writable persistence (symlinked as `/HBpersistence`) |
| `/mnt/hmisql` | HMI SQL database (`DataPST.db`) |
| `/mnt/mediadisk` | Media library |
| `/mnt/efs-system` | System files (read-only in practice) |
| `/tmp` | tmpfs (clears on reboot) |
| `/HBpersistence/rns` | Permanent package payload location |

## Archive Locations

- CORE archive: source, scripts, built artifacts, resume guide
- FIRMWARE archive: unpacked `efs_out/` + `ifs_out/` for RE
- Excluded (re-derivable): Ghidra, raw firmware splits, QNX ISO, full BTstack checkout

## Next Practical Steps

1. Clear media player persistence files to resolve AUX lock.
2. Retest fixed exFAT driver on-unit.
3. Finish F3S writer for permanent flash deployment.
4. Complete Bluetooth cover-art path (btmedia is scaffolded).
5. Rebuild NTFS with the same io-blk fix as exFAT.
