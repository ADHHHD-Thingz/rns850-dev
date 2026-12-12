# RNS850 Development

Reverse-engineering and enhancement of the Volkswagen RNS850 (Touareg) MMI3G+ head unit.

## System

- **Unit:** VW RNS850 (Touareg) = Harman HN+ / MMI3G+
- **OS:** QNX Neutrino 6.3.2
- **CPU:** Renesas SH7785 (SH-4A, little-endian)
- **DSP:** TI DM642

## Contents

| File | Description |
|------|-------------|
| `RNS850_PROJECT_ARCHIVE.md` | Project state, technical findings, next steps |
| `RNS850_FILE_CATALOG.md` | File types, purposes, extraction tools |
| `CHAIN_ANALYSIS.md` | USB-to-screen video playback chain |
| `NvDspCodecs_full.asm` | Full C64x disassembly of DSP codecs |

## Key Findings

- **exFAT driver fix:** Set `req.info = devobj` to prevent io-blk wedge
- **Video width limit:** `width < 720` assertion in `NvDspCodecs.elf`
- **Media persistence:** Source preference in `generalPersistencyData_MMEPlayerPresCtrl`
- **Deploy method:** `copie_scr.sh` XOR-encoded SD card overlay

## Tools

- Ghidra 12.2 (C6000 extension for DSP)
- Capstone C64x disassembly
- LZO for IFS unpack/repack
- CFR for Java decompilation

## Status

Active development. See `RNS850_PROJECT_ARCHIVE.md` for current state.
