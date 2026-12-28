#!/bin/bash
# Make the PERMANENT flashable zip from recovery.img (same build output).
# Patch 0009 (Sir order 2026-12-28): one zip carries recovery + flags-2
# vbmeta disabler, both slots, so the user never needs a separate
# vbmeta step. Live-proven sequence on OxygenOS 12 F.22, 2026-12-28:
# this zip -> permanent recovery opens -> Format Data -> first system
# boot -> recovery decrypts storage. Format Data is mandatory because
# disabling vbmeta verification changes the root of trust.
# Usage: make-flashable-zip.sh <recovery.img> <output.zip>
set -euo pipefail
IMG="$1"; OUT="$2"
SIZE=$(stat -c %s "$IMG")
IMG_MD5=$(md5sum "$IMG" | cut -d' ' -f1)
WORK=$(mktemp -d)
mkdir -p "$WORK/META-INF/com/google/android"
cp "$IMG" "$WORK/recovery.img"

# Generate the flags-2 vbmeta disabler from source, never a stored
# binary: AVB0 header, libavb 1.0, flags=2 (verification disabled,
# hashtree kept), release string, zero padding to 4096 bytes.
# Byte-identical to the live-proven image, MD5 locked below.
python3 - "$WORK/vbmeta.img" <<'PYEOF'
import struct, sys
d = bytearray(4096)
d[0:4] = b'AVB0'
struct.pack_into('>I', d, 4, 1)    # required_libavb_version_major
struct.pack_into('>I', d, 120, 2)  # flags: verification disabled
r = b'Billumia vbmeta disabler'
d[128:128 + len(r)] = r
open(sys.argv[1], 'wb').write(d)
PYEOF
VB_MD5=$(md5sum "$WORK/vbmeta.img" | cut -d' ' -f1)
[ "$VB_MD5" = "9eaf1e9327b8b926b15780492b8b1852" ] || {
  echo "FAIL: generated vbmeta MD5 $VB_MD5 != live-proven image" >&2; exit 1; }
echo "vbmeta disabler generated OK (flags 2, MD5 $VB_MD5)"

cat > "$WORK/META-INF/com/google/android/updater-script" <<'EOF'
# TWRP hotdog by Billumia
EOF
cat > "$WORK/META-INF/com/google/android/update-binary" <<EOF
#!/sbin/sh
# TWRP for OnePlus 7T Pro (hotdog) by Billumia - PERMANENT
# Flashes recovery to BOTH slots (recovery_a and recovery_b) and
# flags-2 vbmeta (verification disabled) to BOTH slots (vbmeta_a
# and vbmeta_b), so permanent recovery is not rejected as destroyed
# by stock vbmeta AVB chain verification.
OUTFD=\$2
ZIPFILE=\$3
ui_print() { echo "ui_print \$1" > /proc/self/fd/\$OUTFD; echo "ui_print" > /proc/self/fd/\$OUTFD; }
abort() { ui_print "ERROR: \$1"; exit 1; }
ui_print "=================================================="
ui_print "TWRPBILLUM   IA      HO   TDOGTWRP     BILLUMIA"
ui_print "HOTDOGTWRP   BI      LL   UM     IA    HO     TD"
ui_print "    OG       TW  RP  BI   LL     UM    IA     HO"
ui_print "    TD       OG  TW  RP   BILLUMIA     HOTDOGTW"
ui_print "    RP       BI  LL  UM   IA  HO       TD"
ui_print "    OG        TW RP BI    LL   UM      IA"
ui_print "    HO         TD  OG     TW    RP     BI"
ui_print "        Recovery for OnePlus 7T Pro (hotdog)"
ui_print "        by Billumia - PERMANENT"
ui_print "        Recovery + vbmeta disabler, both slots"
ui_print "=================================================="
ui_print "WARNING: FORMAT DATA IS MANDATORY AFTER THIS ZIP."
ui_print "WARNING: Disabling vbmeta verification changes the"
ui_print "root of trust. Existing encrypted data will NOT"
ui_print "decrypt until you reboot to recovery and run"
ui_print "Wipe > Format Data. ALL DATA WILL BE ERASED."
ui_print "Back up everything before flashing this zip."
ui_print "Back up stock vbmeta too if you may need to return"
ui_print "to stock verification later."
ui_print "=================================================="
DEVICE=\$(getprop ro.product.device)
VENDOR_DEVICE=\$(getprop ro.product.vendor.device)
BUILD_PRODUCT=\$(getprop ro.build.product)
# ossi is what ro.product.device reports in the stock OxygenOS
# state; accept it only when another prop proves hotdog.
# Colon-joined patterns match whole fields only (hotdogx fails).
case "\$DEVICE:\$VENDOR_DEVICE:\$BUILD_PRODUCT" in
  hotdog:*|OnePlus7TPro:*|*:hotdog:*|*:OnePlus7TPro:*|*:*:hotdog|*:*:OnePlus7TPro) ;;
  *) abort "Wrong device: \$DEVICE/\$VENDOR_DEVICE/\$BUILD_PRODUCT (expected hotdog)" ;;
esac
ui_print "Device OK: \$DEVICE/\$VENDOR_DEVICE/\$BUILD_PRODUCT"
mkdir -p /tmp/twrp-install || abort "Cannot create work directory"
cd /tmp/twrp-install || abort "Cannot enter work directory"
unzip -o "\$ZIPFILE" recovery.img vbmeta.img >/dev/null 2>&1 || abort "Cannot extract images from zip"
[ -f recovery.img ] || abort "recovery.img missing in zip"
[ -f vbmeta.img ] || abort "vbmeta.img missing in zip"
# Preflight: all four partitions must exist before writing anything.
for PART_NAME in recovery_a recovery_b vbmeta_a vbmeta_b; do
  [ -b "/dev/block/bootdevice/by-name/\$PART_NAME" ] || abort "Partition not found: \$PART_NAME"
done
# Verify BOTH images fully before any partition is written.
VB_SIZE=\$(stat -c %s vbmeta.img)
[ "\$VB_SIZE" = "4096" ] || abort "vbmeta size mismatch: \$VB_SIZE"
VB_MD5=\$(md5sum vbmeta.img | cut -d' ' -f1)
[ "\$VB_MD5" = "9eaf1e9327b8b926b15780492b8b1852" ] || abort "vbmeta hash mismatch"
ui_print "vbmeta disabler OK (flags 2, verification off)"
IMG_SIZE=\$(stat -c %s recovery.img)
[ "\$IMG_SIZE" = "$SIZE" ] || abort "Recovery size mismatch: \$IMG_SIZE"
IMG_MD5=\$(md5sum recovery.img | cut -d' ' -f1)
[ "\$IMG_MD5" = "$IMG_MD5" ] || abort "Recovery hash mismatch"
ui_print "Recovery OK: \$IMG_SIZE bytes, hash verified"
# vbmeta first, then recovery, both slots, read-back hash each.
for SLOT in a b; do
  PART=/dev/block/bootdevice/by-name/vbmeta_\$SLOT
  ui_print "Flashing vbmeta_\$SLOT ..."
  dd if=vbmeta.img of="\$PART" bs=4096 || abort "Flash failed: vbmeta_\$SLOT"
  sync
  PART_MD5=\$(dd if="\$PART" bs=4096 count=1 2>/dev/null | md5sum | cut -d' ' -f1)
  [ "\$PART_MD5" = "\$VB_MD5" ] || abort "Verify failed: vbmeta_\$SLOT hash mismatch"
  ui_print "vbmeta_\$SLOT OK (read-back hash verified)"
done
BLOCKS=\$(( (IMG_SIZE + 1048575) / 1048576 ))
for SLOT in a b; do
  PART=/dev/block/bootdevice/by-name/recovery_\$SLOT
  ui_print "Flashing recovery_\$SLOT ..."
  dd if=recovery.img of="\$PART" bs=1048576 || abort "Flash failed: recovery_\$SLOT"
  sync
  PART_MD5=\$(dd if="\$PART" bs=1048576 count=\$BLOCKS 2>/dev/null | head -c "\$IMG_SIZE" | md5sum | cut -d' ' -f1)
  [ "\$PART_MD5" = "\$IMG_MD5" ] || abort "Verify failed: recovery_\$SLOT hash mismatch"
  ui_print "recovery_\$SLOT OK (read-back hash verified)"
done
rm -rf /tmp/twrp-install
ui_print "=================================================="
ui_print "Done. Recovery + vbmeta disabler are installed"
ui_print "permanently on both slots."
ui_print "NEXT STEP (MANDATORY): reboot to recovery, then"
ui_print "Wipe > Format Data. ALL DATA WILL BE ERASED."
ui_print "Then boot the system once and let it finish."
ui_print "WARNING: flash order matters. Always flash the"
ui_print "ROM zip FIRST and this zip AFTER it. A ROM or OTA"
ui_print "flash restores stock vbmeta and stock recovery,"
ui_print "which blocks this recovery again. Re-flash this"
ui_print "zip after every ROM flash, before first boot."
ui_print "=================================================="
exit 0
EOF
chmod +x "$WORK/META-INF/com/google/android/update-binary"
(cd "$WORK" && zip -r -q "$OUT" META-INF recovery.img vbmeta.img)
rm -rf "$WORK"
echo "Made $OUT (recovery $SIZE bytes MD5 $IMG_MD5, vbmeta MD5 $VB_MD5)"
unzip -l "$OUT"
