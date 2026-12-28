#!/system/bin/sh
# Billumia patch 0008/0009: auto-detect ROM type for Format Data.
# The CURRENT slot is trusted: a ROM always flashes to the inactive
# slot and the other slot keeps the old ROM, so on every ROM change
# the slots disagree by design. Refusing on disagreement (patch
# 0008) made Format Data refuse exactly when it is needed (live
# proof 2026-12-29: slot A crDroid, slot B OxygenOS, Unknown).
# The other slot is detected for the log line only, never a refuse.
# If the CURRENT slot is uncertain, still refuse (exit 3) so a
# wrong filesystem can never be written.
# Strict parse, only the two known configs:
#   fileencryption=ice...                  -> ext4, policy 1 (stock)
#   fileencryption=...:v2[+...|:...]       -> f2fs, policy 2 (custom)
# crDroid writes :v2+inlinecrypt_optimized; the + form must match.
# Read-only: vendor mapper mounted ro on a private mountpoint,
# /vendor (recovery HALs) is never touched, always unmounted.
# Test overrides (never set in recovery): BH_FSTAB_FILE (current),
# BH_FSTAB_FILE_OTHER (other slot), BH_SLOT.

slot="${BH_SLOT:-$(getprop ro.boot.slot_suffix 2>/dev/null)}"
fail() { echo "BHDETECT_FAIL reason=$1 slot=$slot"; exit 3; }

case "$slot" in
    _a) other=_b ;;
    _b) other=_a ;;
    *) fail bad_slot ;;
esac

# detect_slot <suffix> <fstab_override> -> echoes "fs policy rom" or fails
detect_slot() {
    dslot="$1"; override="$2"
    mnt="/tmp/bh_vendor$dslot"
    mounted_here=0
    fstab=""
    if [ -n "$override" ]; then
        fstab="$override"
    else
        dev="/dev/block/mapper/vendor$dslot"
        [ -b "$dev" ] || return 3
        existing=$(awk -v d="$dev" '$1==d {print $2; exit}' /proc/mounts 2>/dev/null)
        if [ -n "$existing" ]; then
            mnt="$existing"
        else
            mkdir -p "$mnt" || return 3
            mount -o ro -t ext4 "$dev" "$mnt" 2>/dev/null || \
            mount -o ro "$dev" "$mnt" 2>/dev/null || return 3
            mounted_here=1
        fi
        for f in "$mnt/etc/fstab.qcom" "$mnt"/etc/fstab.*; do
            [ -f "$f" ] && { fstab="$f"; break; }
        done
        if [ -z "$fstab" ]; then
            [ "$mounted_here" = 1 ] && umount "$mnt" 2>/dev/null
            return 3
        fi
    fi
    line=$(grep -E '[[:space:]]/data[[:space:]]' "$fstab" 2>/dev/null | head -n 1)
    [ "$mounted_here" = 1 ] && umount "$mnt" 2>/dev/null
    [ -n "$line" ] || return 3
    enc=$(echo "$line" | sed -n 's/.*fileencryption=\([^,[:space:]]*\).*/\1/p')
    case "$enc" in
        *:v2|*:v2:*|*:v2+*) echo "f2fs 2 custom" ;;
        ice|ice:*)           echo "ext4 1 stock" ;;
        *) return 3 ;;
    esac
}

cur=$(detect_slot "$slot" "$BH_FSTAB_FILE") || fail current_uncertain
oth=$(detect_slot "$other" "$BH_FSTAB_FILE_OTHER" | awk '{print $3}')
[ -n "$oth" ] || oth="unknown"
set -- $cur
echo "BHDETECT fs=$1 policy=$2 rom=$3 slot=$slot other=$other other_rom=$oth"
exit 0
