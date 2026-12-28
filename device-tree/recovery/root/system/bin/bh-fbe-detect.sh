#!/system/bin/sh
# Billumia dual FBE policy detect (OxygenOS + Custom).
# Read-only: reads ROM vendor fstab userdata lines and presets
# bh.fbe.policy for vold patch 0004 and patch 0007 Format Data.
# FBE metadata (fileencryption options) decides; fstype is only a hint.
# Patch 0007: check BOTH slots. bh.fbe.policy always presets the
# CURRENT slot policy so decrypt keeps the Patch 0006 proven preset.
# If the two slots disagree (stock on one, custom on the other),
# bh.fbe.format_ask=1 tells the Format Data guard to ask the user
# instead of silently formatting the wrong filesystem; the decrypt
# preset is never removed to signal that.
# This script never writes to data and never installs a key. The
# other-slot vendor mount is read-only and always unmounted again.

log() { echo "bh-fbe-detect: $*" >> /tmp/recovery.log; }

policy_of_fstab() {
    line=$(grep -E '[[:space:]]/data[[:space:]]' "$1" 2>/dev/null | head -n 1)
    [ -n "$line" ] || return
    case "$line" in
        *fileencryption=*":v2"*) echo 2 ;;
        *fileencryption=ice*) echo 1 ;;
        *fileencryption=*) echo 1 ;;
        *" f2fs "*) echo 2 ;;
        *" ext4 "*) echo 1 ;;
    esac
}

policy=""
for fstab in /vendor/etc/fstab.qcom /vendor/etc/fstab.* /odm/etc/fstab.*; do
    [ -f "$fstab" ] || continue
    policy=$(policy_of_fstab "$fstab")
    [ -n "$policy" ] && break
done

# Other slot vendor (logical partition in super), read-only.
slot=$(getprop ro.boot.slot_suffix)
case "$slot" in
    _a) other=_b ;;
    _b) other=_a ;;
    *) other="" ;;
esac
other_policy=""
if [ -n "$other" ] && [ -b "/dev/block/mapper/vendor$other" ]; then
    mkdir -p /tmp/bh_vendor_other
    if mount -o ro "/dev/block/mapper/vendor$other" /tmp/bh_vendor_other 2>/dev/null; then
        for fstab in /tmp/bh_vendor_other/etc/fstab.qcom /tmp/bh_vendor_other/etc/fstab.*; do
            [ -f "$fstab" ] || continue
            other_policy=$(policy_of_fstab "$fstab")
            [ -n "$other_policy" ] && break
        done
        umount /tmp/bh_vendor_other 2>/dev/null
    fi
fi
log "slot=$slot policy=$policy other=$other other_policy=$other_policy"

if [ "$policy" = "1" ] || [ "$policy" = "2" ]; then
    setprop bh.fbe.policy "$policy"
    log "preset bh.fbe.policy=$policy from current slot vendor fstab"
    if [ -n "$other_policy" ] && [ "$policy" != "$other_policy" ]; then
        setprop bh.fbe.format_ask 1
        log "slots disagree, Format Data will ask the user"
    else
        setprop bh.fbe.format_ask 0
    fi
else
    setprop bh.fbe.format_ask 1
    log "current slot vendor fstab not readable, vold will detect policy itself, Format Data will ask the user"
fi
exit 0
