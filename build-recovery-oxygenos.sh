#!/usr/bin/env bash
# Billumia TWRP - hotdog OxygenOS 10/11/12 line.
# Check mode: verifies the tree carries every feature of the Android 16
# line plus OxygenOS decryption config. The real build runs on GitHub
# Actions (workflow_dispatch only). No flash from here, ever.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
source config/f22.env

log() { printf '[oos-recovery] %s\n' "$*"; }
die() { printf '[oos-recovery] FAIL: %s\n' "$*" >&2; exit 1; }
need() { grep -q "$1" "$2" || die "missing '$1' in $2"; }

log "Device $DEVICE, target OxygenOS 10/11/12 (F.22 facts: $ROM_BUILD)"
log "Decrypt target UNTESTED until live test on OxygenOS data."

[ "$DATA_FS" = "ext4" ]      || die "F.22 /data must be ext4"
[ "$FBE_POLICY" = "v1" ]     || die "F.22 is FBEv1-style"
[ "$WRAPPEDKEY" = "absent" ] || die "F.22 has no wrappedkey"
[ "$KEYMASTER" = "4.0" ]     || die "F.22 keymaster is 4.0"
[ "$GATEKEEPER" = "1.0" ]    || die "F.22 gatekeeper is 1.0"

FSTAB=device-tree/recovery/root/system/etc/recovery.fstab
FLAGS=device-tree/recovery/root/system/etc/twrp.flags
BOARD=device-tree/BoardConfig.mk

# Auto-detect both userdata configs:
#  A) OxygenOS 10/11/12: ext4, fileencryption=ice (FBEv1)
#  B) custom/Android 16: f2fs, fileencryption=...:v2 (FBEv2)
need 'userdata.*/data.*ext4.*fileencryption=ice' "$FSTAB"
need 'userdata.*/data.*f2fs.*fileencryption=.*:v2' "$FSTAB"
need 'keydirectory=/metadata/vold/metadata_encryption' "$FSTAB"

# vendor_dlkm option KEPT (Sir order): absent on F.22, present on
# Android 13-17 custom ROMs.
need 'vendor_dlkm' "$FSTAB"
need 'Vendor_DLKM' "$FLAGS"
need 'vendor_dlkm' "$BOARD"

# F.22 vendor/odm are EROFS, custom ROMs ext4: auto fstype in flags.
need '^/vendor[[:space:]]*auto' "$FLAGS"
need '^/odm[[:space:]]*auto' "$FLAGS"

need 'TW_USE_FSCRYPT_POLICY := 2' "$BOARD"
need 'TW_INCLUDE_CRYPTO_FBE := true' "$BOARD"
need 'TW_INCLUDE_FBE_METADATA_DECRYPT := true' "$BOARD"
need 'BOARD_USES_QCOM_FBE_DECRYPTION := true' "$BOARD"

for f in tools/apply-fixes.py tools/bhlock_action.cpp.txt \
         tools/bhlock_pages.xml \
         tools/metadata_yes_page.xml tools/make-flashable-zip.sh \
         patches/0001-vold-metadata-options-format-from-prop.patch \
         patches/0002-twrp-resetprops-options-format-default-1.patch \
         patches/0003-libfscrypt-bypass-policy-ioctl.patch \
         patches/0004-vold-dual-fbe-policy-runtime.patch \
         patches/0005-twrp-clone-profile-no-fake-prompt.patch \
         patches/0006-twrp-clone-decrypt-users-guard.patch \
         patches/0007-twrp-rom-aware-format-data.patch \
         patches/0008-twrp-auto-detect-format-data.patch \
         device-tree/recovery/root/system/bin/bh-fbe-detect.sh \
         device-tree/recovery/root/system/bin/bh-format-detect.sh \
         device-tree/prebuilt/Image device-tree/prebuilt/Dtb \
         device-tree/prebuilt/Dtbo \
         device-tree/recovery/root/system/bin/android.hardware.keymaster@4.0-service-qti \
         device-tree/recovery/root/system/bin/android.hardware.gatekeeper@1.0-service-qti \
         device-tree/recovery/root/system/bin/qseecomd; do
  [ -f "$f" ] || die "missing file: $f"
done
need 'OxygenOS + Custom' tools/apply-fixes.py
need 'bh.fbe.policy' patches/0004-vold-dual-fbe-policy-runtime.patch
need 'isCloneProfile' patches/0005-twrp-clone-profile-no-fake-prompt.patch
need 'tw_decrypt_users_return' patches/0005-twrp-clone-profile-no-fake-prompt.patch
need 'tw_has_decryptable_user' patches/0006-twrp-clone-decrypt-users-guard.patch
need 'patch 0006 guard' patches/0006-twrp-clone-decrypt-users-guard.patch
need 'patch 0008 guard' patches/0008-twrp-auto-detect-format-data.patch
need 'bhformatdetect' patches/0008-twrp-auto-detect-format-data.patch
need 'BHDETECT_FAIL' device-tree/recovery/root/system/bin/bh-format-detect.sh
need 'v2+*' device-tree/recovery/root/system/bin/bh-format-detect.sh
! grep -q 'slots_disagree' device-tree/recovery/root/system/bin/bh-format-detect.sh || die 'mixed-slot refuse still in detect script'
need 'format_detect_err' tools/apply-fixes.py
need 'ro.product.vendor.device' tools/make-flashable-zip.sh
need 'hash verified' tools/make-flashable-zip.sh
need 'FLASH ORDER WARNING' README.md
need 'clone_user_note' tools/apply-fixes.py
need 'clone_user_skip' tools/apply-fixes.py
need 'ro.crypto.set_dun=true' device-tree/system.prop
need 'recovery_a' tools/make-flashable-zip.sh
need 'recovery_b' tools/make-flashable-zip.sh

log "Check passed: dual userdata auto-detect, vendor_dlkm option kept,"
log "Dual FBE policy runtime detect (patch 0004), all features present."
log "Build: GitHub Actions workflow_dispatch (manual only)."
log "Decrypt on OxygenOS 10/11/12 remains UNTESTED until live test."
