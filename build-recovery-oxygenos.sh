#!/usr/bin/env bash
# Billumia TWRP - hotdog OxygenOS 12.1 F.22 - preparation script.
# Default mode: CHECK ONLY. No build, no flash, no workflow.
# A real build requires Sir's explicit order for that exact step and
# OOS_RECOVERY_BUILD_APPROVED=1 in the environment.
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck disable=SC1091
source config/f22.env

log() { printf '[oos-recovery] %s\n' "$*"; }
die() { printf '[oos-recovery] FAIL: %s\n' "$*" >&2; exit 1; }

log "Device $DEVICE, target $ROM_LABEL ($ROM_BUILD)"
log "Data: $DATA_FS, FBE policy $FBE_POLICY, fileencryption=$FILEENCRYPTION"
log "Keymaster $KEYMASTER, gatekeeper $GATEKEEPER, wrappedkey $WRAPPEDKEY"
log "vendor_dlkm: $VENDOR_DLKM (must stay absent in fstab/flags)"
log "Base line (read-only reference): $BASE_REPO @ $BASE_COMMIT"

# Hard asserts: these facts were verified from the F.22 package itself.
# If any of them drift, stop instead of building on a wrong assumption.
[ "$DATA_FS" = "ext4" ]            || die "F.22 /data must be ext4"
[ "$FBE_POLICY" = "v1" ]           || die "F.22 is FBEv1-style, not v2"
[ "$WRAPPEDKEY" = "absent" ]       || die "F.22 has no wrappedkey"
[ "$VENDOR_DLKM" = "absent" ]      || die "F.22 has no vendor_dlkm"
[ "$KEYMASTER" = "4.0" ]           || die "F.22 keymaster is 4.0"
[ "$GATEKEEPER" = "1.0" ]          || die "F.22 gatekeeper is 1.0"
case "$LOGICAL_PARTITIONS" in
  *vendor_dlkm*) die "vendor_dlkm must not be in the logical list" ;;
esac
# Never let the Android 16 display label leak into this line.
case "$DISPLAY_VERSION" in
  *"Android 16"*) die "display must say OxygenOS 12.1 F.22 only" ;;
esac

for tool in git python3; do
  command -v "$tool" >/dev/null || die "missing tool: $tool"
done
log "Check mode passed. Preparation only - nothing was built."

if [ "${OOS_RECOVERY_BUILD_APPROVED:-0}" != "1" ]; then
  log "Build NOT approved. Stopping here by design."
  log "Next steps needing Sir's order: device-tree rebase, blob match,"
  log "decrypt test-boot proposal, then build proposal."
  exit 0
fi

# --- Build section (unreachable without explicit approval) ---
# TODO after approval, in order:
# 1. Sync TeamWin twrp-12.1 minimal manifest (pin recorded in notes/).
# 2. Copy device tree from base commit, rebase fstab/flags for F.22:
#    ext4/FBEv1, no vendor_dlkm, 15 logical partitions, EROFS vendor/odm.
# 3. Keymaster 4.0 / gatekeeper 1.0 blobs from F.22 vendor + recovery
#    ramdisk; hash-record every blob.
# 4. lunch twrp_hotdog-eng && mka adbd recoveryimage
# 5. Verify image size/hash, both-slot zip, English-only log/banner,
#    display label exactly: $DISPLAY_VERSION
# 6. Test-boot first. Permanent flash is Sir's hand and Sir's decision.
die "build section not implemented yet - preparation stage only"
