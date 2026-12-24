#!/system/bin/sh
# Billumia dual FBE policy detect (OxygenOS + Custom).
# Read-only: reads the ROM vendor fstab userdata line when vendor is
# already mounted and presets bh.fbe.policy for vold patch 0004.
# FBE metadata (fileencryption options) decides; fstype is only a hint.
# If vendor is not readable yet, do nothing: vold detects the policy
# from the additional fstab entry itself before decrypt. This script
# never mounts, never writes to data, never installs a key.

log() { echo "bh-fbe-detect: $*" >> /tmp/recovery.log; }

policy=""
for fstab in /vendor/etc/fstab.qcom /vendor/etc/fstab.* /odm/etc/fstab.*; do
    [ -f "$fstab" ] || continue
    line=$(grep -E '[[:space:]]/data[[:space:]]' "$fstab" 2>/dev/null | head -n 1)
    [ -n "$line" ] || continue
    case "$line" in
        *fileencryption=*":v2"*) policy=2 ;;
        *fileencryption=ice*) policy=1 ;;
        *fileencryption=*) policy=1 ;;
        *)
            # fstype hint only, when no encryption options are present
            case "$line" in
                *" f2fs "*) policy=2 ;;
                *" ext4 "*) policy=1 ;;
            esac
            ;;
    esac
    [ -n "$policy" ] && break
done

if [ "$policy" = "1" ] || [ "$policy" = "2" ]; then
    setprop bh.fbe.policy "$policy"
    log "preset bh.fbe.policy=$policy from vendor fstab"
else
    log "vendor fstab not readable, vold will detect policy itself"
fi
exit 0
