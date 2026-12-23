# Billumia TWRP - OnePlus 7T Pro (hotdog) OxygenOS 12.1 F.22

Status: PREPARATION ONLY. No build has been run. Nothing here is flashable.
Do not flash anything from this repository until a build is approved,
test-booted, and decrypt is proven on OxygenOS F.22 data.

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
- Keymaster 4.0, gatekeeper 1.0 (binaries in vendor and stock recovery
  ramdisk). Blob match for TWRP is UNVERIFIED.
- Stock recovery image 100,663,296 bytes,
  SHA-256 `ab71ff4be52fc3fe9918524c0c6eb8c38ba07d026bed3fa6b4d45b28b389e67b`.

## Rules carried over from the Android 16 line

- Author name: Billumia. Display only what is tested: OxygenOS 12.1 F.22.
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

1. Keymaster 4.0 / gatekeeper 1.0 blob match and stock FBEv1 decrypt.
2. Device tree rebase from the Android 16 line (fstab, flags, blobs).
3. Prebuilt kernel/dtbo choice for F.22 (stock recovery kernel vs own).
4. MTP, USB-OTG (exFAT/NTFS/vfat), fastbootd, slot switch on F.22.
5. Asia/Kolkata clock, vendor/odm mount + backup list (no vendor_dlkm).

## Script

`build-recovery-oxygenos.sh` - preparation/check mode by default.
It verifies the pinned facts and refuses to build unless
`OOS_RECOVERY_BUILD_APPROVED=1` is set after Sir's explicit order.
GitHub workflow is manual-dispatch only and has never been run.
