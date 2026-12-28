# Billumia TWRP - OnePlus 7T Pro (hotdog) OxygenOS + Custom

2026-12-28 Patch 0008: Format Data auto-detects the current slot
ROM (stock ext4/FBEv1 vs custom f2fs/FBEv2), no choice buttons;
uncertain detect refuses the format. Factory Reset removed from
Wipe (Advanced Wipe + Format Data only). Installer device check
accepts ossi when another prop proves hotdog.

2026-12-28 Patch 0007: ROM-aware Format Data (stock ext4/FBEv1 vs
custom f2fs/FBEv2 choice + both-slot vendor fstab detect; decrypt
preset always from the current slot, mixed slots ask before format),
metadata clean with userdata, both-slot hash verify in the zip.

FLASH ORDER WARNING: always flash the ROM zip FIRST and this
recovery zip AFTER it. A ROM flashed after this zip replaces
recovery on its slot with stock recovery, and that slot then falls
back to the other slot. Live-proven 2026-12-28 on OxygenOS 12 F.22.

Status: REAL BUILD LINE. Display "OxygenOS + Custom": dual-FBE runtime
detect (patch 0004) decrypts custom FBEv2 data (live-proven on crDroid
Android 16, 2026-12-25) and targets stock OxygenOS FBEv1 data, which
remains UNTESTED until live test on OxygenOS. Full device tree, patches
and tools copied from the Android 16 line (all features retained:
double lock, banner, metadata yes-gate, MTP, NTFS/exFAT, Kolkata clock,
EFS/modem backup, both-slot zip). Do not flash until test-booted and
decrypt proven for your ROM. Clone/tied profile data cannot be
decrypted separately in recovery (patch 0005): it unlocks with the main
user in system and is excluded from backup with a clear warning.

## Why a separate repository

The Android 16 / crDroid recovery lives in `rajlabrepo/twrp-hotdog`
(base commit `78785c9edb3db204651552b73da8bb1f7a47fc5d`, settings-fix build).
That line is live-tested and must not be disturbed. OxygenOS work gets its
own repository and its own script, exactly like the OxygenOS kernel line
(`rajlabrepo/billuhunter-hotdog-oxygenos`).

## Verified F.22 facts this line is built on

Source: full OTA `HD1911_11.F.22_3220_202303231815`, zip MD5
`7e0fb2d337be859b88af9ab04634bf7c`, extracted and verified on VM
2026-12-24 (see notes/F22-FACTS.md).

- Android 12, OxygenOS V12.1, security patch 2022-12-05, A/B, wipe=0.
- Kernel `4.14.180-perf+`, clang 10.0.7, boot/recovery header v2.
- 41 payload partitions, 15 logical partitions in dynamic group.
- `vendor_dlkm` does NOT exist on F.22. vendor and odm are EROFS read-only.
- `/data`: ext4, inlinecrypt, `fileencryption=ice`,
  keydirectory `/metadata/vold/metadata_encryption`, no wrappedkey,
  no `:v2` policy = FBEv1-style. This is the opposite of crDroid
  (FBEv2/f2fs), so decrypt config must differ from the Android 16 line.
- Keymaster 4.0, gatekeeper 1.0. Blob match VERIFIED 2026-12-24:
  keymaster service, qseecomd and libqtikeymaster4.so in this tree are
  MD5-identical to the F.22 stock recovery ramdisk copies.
- vendor_dlkm option KEPT (Sir order) even though F.22 lacks it:
  Android 13-17 custom ROMs have it. Present in fstab, twrp.flags
  (mount + backup + flashimg) and BoardConfig partition list.
- Dual userdata auto-detect: ext4 fileencryption=ice (OxygenOS
  10/11/12, FBEv1, TW_USE_FSCRYPT_POLICY=1) and f2fs :v2 (custom).
- vendor/odm fstype auto in twrp.flags (EROFS on F.22, ext4 custom).
- Stock recovery image 100,663,296 bytes,
  SHA-256 `ab71ff4be52fc3fe9918524c0c6eb8c38ba07d026bed3fa6b4d45b28b389e67b`.

## Rules carried over from the Android 16 line

- Author name: Billumia. Display: OxygenOS + Custom (custom decrypt proven, OxygenOS FBEv1 untested).
- Recovery lock first, then decrypt. Wrong entry fails closed.
- Metadata wipe: warning + typed yes, never auto-selected.
- Identity partitions (modemst1/2, fsg, fsc, persist, param):
  backup-only, never default restore, never wipe.
- Both slots (`recovery_a` / `recovery_b`) from one build.
- English only in scripts, logs and artifacts.
- No build, flash, wipe or workflow run without Sir's explicit order
  for that exact step. Test-boot before any permanent flash.
- Decrypt pass means: correct PIN/pattern, real internal-storage files,
  small backup + restore, slot switch. Recovery merely opening is not a pass.

## Unverified (must be proven, in order)

1. Stock FBEv1 decrypt on OxygenOS 10/11/12 data (blobs hash-matched).
2. MTP, USB-OTG (exFAT/NTFS/vfat), fastbootd, slot switch on OxygenOS.
3. vendor/odm EROFS mount via auto fstype; vendor_dlkm on custom ROMs.

## Script

`build-recovery-oxygenos.sh` - check mode: asserts dual-config
auto-detect, vendor_dlkm option, FBEv1 policy, all features present.
Real build: GitHub Actions workflow_dispatch (manual only), produces
recovery.img + TWRP-hotdog-Billumia-OxygenOS.zip (both slots).
