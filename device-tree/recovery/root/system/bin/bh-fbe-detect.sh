#!/system/bin/sh
# Billumia dual FBE policy detect (OxygenOS + Custom).
# Read-only: reads the ROM vendor fstab userdata line when vendor is
# already mounted and presets bh.fbe.policy for vold patch 0004.
# FBE metadata (fileencryption options) decides; fstype is only a hint.
# Patch 0008: decrypt preset only, exactly as proven in Patch 0006.
# Format Data auto-detects fresh at format time via
# bh-format-detect.sh, when dynamic partitions are mapped.
# If vendor is not readable yet, do nothing: vold detects the
# policy itself before decrypt. Never mounts, never writes data.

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

if [ "$policy" = "1" ] || [ "$policy" = "2" ]; then
    setprop bh.fbe.policy "$policy"
    log "preset bh.fbe.policy=$policy from vendor fstab"
else
    log "vendor fstab not readable, vold will detect policy itself"
fi
exit 0
