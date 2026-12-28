#!/system/bin/sh
# Billumia patch 0008: auto-detect ROM type for Format Data.
# BOTH slots are detected and must agree: if the slots disagree
# (stock on one, custom on the other) or either is uncertain, exit 3
# and the caller refuses to format, so a wrong filesystem can never
# be written. Flash the ROM to the other slot too (or reboot to
# recovery after flashing) so both slots match, then format.
# Strict parse, only the two known configs:
#   fileencryption=ice...        -> ext4, policy 1 (stock OxygenOS)
#   fileencryption=...:v2        -> f2fs, policy 2 (custom ROM)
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
        *:v2|*:v2:*) echo "f2fs 2 custom" ;;
        ice|ice:*)   echo "ext4 1 stock" ;;
        *) return 3 ;;
    esac
}

cur=$(detect_slot "$slot" "$BH_FSTAB_FILE") || fail current_uncertain
oth=$(detect_slot "$other" "$BH_FSTAB_FILE_OTHER") || fail other_uncertain
[ "$cur" = "$oth" ] || fail slots_disagree

set -- $cur
echo "BHDETECT fs=$1 policy=$2 rom=$3 slot=$slot other=$other"
exit 0
