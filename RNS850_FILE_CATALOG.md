# RNS850 Inventory File Catalog — Purpose and Extraction Tools

Systematic analysis of files from the full unit inventory and extracted firmware (efs_out / ifs_out).

## Summary Counts (from full_inventory.txt)
- PNG images: 2659
- ANS audio prompts: 4136
- Precomp graphics: 245
- ESD HMI screens: 185
- Shared libraries (.so): 178
- Shell scripts (.sh): 107
- Configs (.cfg/.conf): 105
- Trace scopes (.hbtc): 99
- Text files: 233
- Databases (.db/.DB): ~22
- WAV audio: 15
- Map archives (.xar): 13
- Fonts (.ttf): 9

## File Type Catalog

### 1. ELF Binaries and Shared Libraries (.so, .elf, bare executables)
**Purpose:** Core system binaries, drivers, media engines, HMI apps, filesystem modules.
**Examples:**
- `/usr/apps/MMI3GMedia`, `MMI3GNavigation`, `MMI3GTelephone`, `MMI3GMisc` — HMI application processes
- `/sbin/io-media-nvidia` — NVIDIA media I/O
- `/etc/NvDspCodecs.elf` — DSP codec library (TI C64x)
- `/lib/dll/fs-dos.so`, `fs-exfat.so` — filesystem modules
- `/bin/j9` — IBM J9 Java VM
**Extraction / Decompilation tools:**
- `readelf`, `objdump` (SH4 little-endian): `sh4-linux-gnu-objdump -d`
- Ghidra with SH-4 processor module
- For DSP (NvDspCodecs.elf): TI C6000 disassembler or Ghidra C64x
- `strings`, `nm` for symbols

### 2. IFS / EFS Images (.ifs, .efs, imagefs)
**Purpose:** QNX boot images and flash filesystems.
**Magic:** `imagefs` (IFS), F3S/FFS3 for EFS.
**Examples:** ifs-root.ifs, efs-system.efs, efs-extended.efs
**Extraction tools:**
- Custom LZO block decompressor (format: `[u16 BE clen][LZO]` starting at offset 0xd108)
- `qnx_ifs_unpack.py` (in tools/)
- `f3s_reader.py` for EFS extent reassembly
- `ifsdump` (built from lzo-2.10 + zlib)

### 3. IBM J9 VM Image (lsd.jxe)
**Purpose:** HMI Java application runtime (rom.classes + META-INF). Not a standard JAR.
**Location:** `/mnt/ifs-root/lsd/lsd.jxe` (or carved from IFS)
**Header:** ZIP magic (`PK`) but contains `rom.classes` with J9ROMClass structures.
**Extraction tools:**
- `jxe2jar` / custom J9 ROM-class parser (`j9dis.py`)
- Carve at known offsets (e.g. 0x1883ef8)
- `cfr.jar` or other Java decompilers after conversion to standard classes
- Direct J9 opcode disassembly for quick methods

### 4. ESD Screen Definitions (.esd)
**Purpose:** HMI page layouts (text-based screen, choice, value, label, script, button definitions).
**Format:** Latin-1 text with 0xFF padding. Keywords: `screen`, `choice`, `value`, `label`, `script`, `button`.
**Examples:** Engineering screens, Media.esd, Apps page candidates.
**Extraction / Editing tools:**
- Plain text editor (after Latin-1 cleanup)
- Custom ESD parser/recompiler (`esd_tool`)
- Round-trip validation required

### 5. PNG Images (.png)
**Purpose:** Icons, thumbnails, UI graphics, splash screens.
**Magic:** `89 50 4E 47` (standard PNG)
**Extraction tools:**
- Standard image tools (`pngcrush`, ImageMagick, GIMP)
- Higher-resolution redraws already performed for 198 symbols

### 6. ANS Audio Prompts (.ans)
**Purpose:** Speech synthesis / voice guidance audio fragments (SSS/TTS).
**Examples:** `en_US_the_track_was_not_recognized.ans`
**Extraction tools:**
- Likely raw or lightly compressed audio; examine header then convert with `ffmpeg` or custom decoder
- Related to SSS (Speech Synthesis System)

### 7. Precomp Graphics (.precomp)
**Purpose:** Pre-rendered navigation arrow / off-road / destination graphics.
**Examples:** `arr_n.precomp`, `uturn.precomp`, `zielflagge.precomp`
**Extraction tools:**
- Custom format (likely proprietary); reverse from NavCore or map styles
- May be raw bitmap or simple compressed image

### 8. WAV Audio (.wav)
**Purpose:** Ringtones and system tones.
**Magic:** `RIFF....WAVE`
**Extraction tools:**
- Standard audio tools (`ffmpeg`, Audacity)

### 9. Map Archives (.xar)
**Purpose:** Navigation map data packages.
**Examples:** `VW526_MapArchive_H_06_10.xar`
**Extraction tools:**
- Proprietary; may require NavCore tools or custom parser
- Related to SDS (Speech Dialog System) and map styles

### 10. Databases (.db, .DB, .sql)
**Purpose:** Media library, HMI persistence, address book, map indexes.
**Examples:**
- `DataPST.db` (SQLite) — HMI persistence
- `mme.sql` / `mme_data.sql` — media engine schema
- `addressbook.db`
- Large `.DB` files (map indexes)
**Extraction tools:**
- `sqlite3` for SQLite files
- Custom parsers for proprietary DB formats
- SQL dumps for schema

### 11. Configs and Scripts (.cfg, .conf, .sh, .hbtc, .properties)
**Purpose:** System configuration, startup, tracing, media settings.
**Examples:**
- `mmi3g-srv-starter.cfg` — service startup (patched version was a remnant)
- `mme.conf` — media engine
- `.hbtc` — HBTracePersistence (text)
- Shell scripts for install/revert
**Extraction tools:**
- Plain text editor
- No decompression needed

### 12. Compressed / Special (.z, .sig, .ipf)
**Purpose:** SWDL logs, signatures, firmware packages.
**Examples:** `PostSWDL.z`, `PreSWDL.z` under `/mnt/efs-persist/SWDL`
**Extraction tools:**
- Examine magic; may be zlib, custom, or just renamed
- `.sig` — signature files (verify with known keys)
- `.ipf` — firmware packages (custom format)

### 13. Fonts (.ttf)
**Purpose:** UI fonts (VW Thesis Sans family).
**Extraction tools:**
- Standard font tools (FontForge, otfinfo)

### 14. Other
- `.CVA` — coded values / calibration
- `.iso` — SDS data ISO (Joliet)
- `.pic` — browser images
- `.ndp` / `.spm` — speech/matrix data

## Priority Extraction Targets

| Target | Why | Tool |
|--------|-----|------|
| `lsd.jxe` | Full HMI page logic | jxe2jar + J9 disassembler |
| `NvDspCodecs.elf` | Video/audio codec limits | Ghidra C64x or TI tools |
| `fs-dos.so` / `fs-exfat.so` | Filesystem ABI | sh4-linux-gnu-objdump / Ghidra SH4 |
| ESD files | Page layouts | Custom ESD parser |
| `generalPersistencyData_MMEPlayerPresCtrl` | Media source state | Binary structure analysis |
| IFS/EFS images | Full system dump | LZO + f3s_reader |

## Notes
- Most user-facing media state lives in `/mnt/efs-persist/EarlyPersistencyFiles/`.
- Package remnants were limited to `PATCHED_mmi3g-srv-starter.cfg` and its backup (already removed).
- The unit inventory shows a clean post-cleanup state with media database emptied.

## Newly Available Tools (2026-12-13)

### Decompilation / Analysis
| Tool | File | Purpose | Notes |
|------|------|---------|-------|
| Ghidra C6000 extension | `ghidra_12.2_PUBLIC_20261025_C6000.zip` | TI C64x/C6000 processor support for Ghidra | Drop into Ghidra extensions; enables disassembly of `NvDspCodecs.elf` |
| CFR 0.152 | `cfr-0.152.jar` | Java decompiler | `java -jar cfr-0.152.jar class.class` — use after jxe→jar conversion |
| jar2jxe reconstruction | `jar2jxe_reconstruction.tar.gz` | Rebuild JXE from JAR | Contains `create_rom_class.c`, `layout_fixup.c`, `libjxe_rom.a` |
| lsd-2.jxe | `lsd-2.jxe` (24 MB) | Full HMI J9 image | ZIP magic + `rom.classes`; carve or use jxe2jar |

### Firmware Writers
| Tool | File | Purpose | Status |
|------|------|---------|--------|
| IFS imagefs writer | `ifs_imagefs_writer-2.py` | Rebuild bootable IFS from directory tree | Uses LZO chunks; needs `lzo_chunk_compress.c` |
| F3S complete writer | `efs_complete_writer-2.py` | Replace or grow files in EFS | In-place if fits, else append extent |
| F3S extent allocator | `efs_extent_allocator-3.py` | Allocate free regions in F3S | Tracks used regions; best-effort next-pointer update |

### Libraries / Toolchains
| Tool | File | Purpose |
|------|------|---------|
| LZO 2.10 | `lzo-2.10.tar-2.gz` | Compression library for IFS unpack/repack |
| uClibc-ng 1.0.60 | `uClibc-ng-1.0.60.tar-2.gz` | Lightweight C library (potential SH4 sysroot) |
| TI CGT C6000 7.4.23 | `ti_cgt_c6000_7.4.23_linux_installer_x86.bin` | Official TI C6000 compiler (for DSP rebuild) |
| QNX sources | `Qnx Sources 29 02 2009.rar` (73 MB) | QNX 6.x kernel/user sources from 2009-02-29 |
| JVM.zip | `JVM.zip` | Legacy IBM WEME / J9 related documentation and PRC files |

### Usage Notes
- **lsd.jxe**: Confirmed ZIP header containing `rom.classes`. Use `jxe2jar` or the jar2jxe reconstruction tools to convert, then CFR to decompile.
- **NvDspCodecs.elf**: Load in Ghidra after installing the C6000 extension. Alternatively use TI CGT tools for disassembly.
- **IFS writer**: Requires the LZO compressor helper; pairs with the existing LZO unpacker.
- **F3S writers**: Best-effort; MD5/age fields left untouched so the unit remains bootable. Test on a copy first.
- **QNX sources RAR**: Needs `unrar` or `7z` to extract. Contains 2009-era QNX sources useful for ABI reference.

## Updated Priority Targets

| Target | Primary Tool | Secondary |
|--------|--------------|-----------|
| `lsd.jxe` | jar2jxe reconstruction + CFR | jxe2jar + CFR |
| `NvDspCodecs.elf` | Ghidra + C6000 extension | TI CGT 7.4.23 |
| IFS rebuild | `ifs_imagefs_writer-2.py` + LZO | — |
| EFS write | `efs_complete_writer-2.py` | `efs_extent_allocator-3.py` |
| SH4 binaries | sh4-linux-gnu-objdump / Ghidra SH4 | QNX sources for ABI |
