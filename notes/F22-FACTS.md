# F.22 verified facts (2026-12-24, this VM extraction)

Package: HD1911_11.F.22_3220_202303231815
Zip: 4,328,752,001 bytes, MD5 7e0fb2d337be859b88af9ab04634bf7c,
SHA-256 6d6729e59ac247f55b3e6abf284a627cda8755d907fb2f62904a9fee6a6d4d3c
payload.bin SHA-256 d128f596cc5fc735dfdf3db1e86d440cfee1faae093566a3be3bc597f01200ac
Metadata: HD1911_11_F.22, Android 12, OxygenOS V12.1,
security patch 2022-12-05, build Q.202303230244, A/B, wipe=0.

Partitions: 41 in payload, dynamic group qti_dynamic_partitions
7,511,998,464 bytes, 15 logical: vendor, system, product, odm,
my_engineering, system_ext, my_product, my_stock, my_heytap,
my_company, my_carrier, my_region, my_preload, my_bigball, my_manifest.
vendor_dlkm ABSENT (manifest + dynamic group + fstab).
vendor 488,243,200 B and odm 147,357,696 B are EROFS read-only.

Boot/recovery: header v2, page 4096, kernel 4.14.180-perf+ clang 10.0.7.
boot 100,663,296 B MD5 c64404948562af1e1407b4bb6b8282e0
recovery 100,663,296 B SHA-256 ab71ff4be52fc3fe9918524c0c6eb8c38ba07d026bed3fa6b4d45b28b389e67b
dtbo 25,165,824 B.

Encryption: /data ext4 inlinecrypt fileencryption=ice
keydirectory=/metadata/vold/metadata_encryption, no wrappedkey, no :v2
= FBEv1-style. /metadata ext4 first_stage_mount formattable.
Keymaster 4.0, gatekeeper 1.0. Decrypt UNPROVEN.

Base recovery line (do not modify): rajlabrepo/twrp-hotdog
commit 78785c9edb3db204651552b73da8bb1f7a47fc5d (Android 16 / crDroid,
FBEv2/f2fs). OxygenOS changes must land here, never there.

Official TWRP reference (Sir point, 2026-12-24): TeamWin
android_device_oneplus_hotdog branch android-11 (official hotdog
Android 10/11 stock+custom) commit 55d7d4e. Its decryption config:
TW_INCLUDE_CRYPTO/FBE, TW_INCLUDE_FBE_METADATA_DECRYPT,
TW_USE_FSCRYPT_POLICY=1, BOARD_USES_METADATA_PARTITION, userdata ext4
fileencryption=ice keydirectory=/metadata/vold/metadata_encryption,
qcom_decrypt + qcom_decrypt_fbe, keymaster@4.0/gatekeeper@1.0
services, ro.crypto.set_dun=true, vendor.gatekeeper.disable_spu=true.
This tree matches all of those (policy set to 1, set_dun added);
keymaster/gatekeeper service binaries MD5-identical to official tree
and to F.22 stock ramdisk. Android 12 (F.22) is our extension on top:
same FBEv1 config, EROFS vendor/odm auto fstype, vendor_dlkm option
kept for custom ROMs. Decrypt still UNTESTED live.
