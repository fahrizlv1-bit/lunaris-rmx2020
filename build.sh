#!/bin/bash
# Jalankan HANYA lewat "crave run", jangan di devspace.
# v2: remove-project mediatek, cek egistec, check yg ga pasti jadi warning aja.
MAINTAINER="fahrizlv1"

rm -rf .repo/local_manifests \
       device/realme/RMX2020 vendor/realme/RMX2020 vendor/realme/RMX2020-ims \
       kernel/realme/RMX2020 \
       hardware/mediatek device/mediatek/sepolicy_vndr
repo init -u https://github.com/Lunaris-AOSP/android -b 16.2 --git-lfs || exit 1
mkdir -p .repo/local_manifests
cat > .repo/local_manifests/rmx2020.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <remote name="szyryjn" fetch="https://github.com/szyryjn911/" />
  <remote name="crd" fetch="https://github.com/crdroidandroid/" />

  <remove-project path="hardware/mediatek" optional="true" />
  <remove-project path="device/mediatek/sepolicy_vndr" optional="true" />

  <project name="android_device_realme_RMX2020" path="device/realme/RMX2020" remote="szyryjn" revision="Lunaris" />
  <project name="kernel_realme_RMX2020" path="kernel/realme/RMX2020" remote="szyryjn" revision="sixteen-qpr2" />
  <project name="proprietary_vendor_realme_RMX2020" path="vendor/realme/RMX2020" remote="szyryjn" revision="16.0" />
  <project name="proprietary_vendor_realme_RMX2020-ims" path="vendor/realme/RMX2020-ims" remote="crd" revision="16.0" />
  <project name="android_hardware_mediatek" path="hardware/mediatek" remote="crd" revision="16.0" />
  <project name="android_device_mediatek_sepolicy_vndr" path="device/mediatek/sepolicy_vndr" remote="crd" revision="16.0" />
</manifest>
XML
/opt/crave/resync.sh || exit 1

D=device/realme/RMX2020
echo "=== dependencies ==="
cat $D/lineage.dependencies 2>/dev/null || echo "no lineage.dependencies"
echo "=== version ==="
grep -rn LUNARIS_VERSION vendor/lineage/config/version.mk vendor/lunaris/config/version.mk 2>/dev/null | head -3
echo "=== WITH_GMS di device tree (kalau := true, export di bawah ketimpa) ==="
grep -rn WITH_GMS $D/*.mk 2>/dev/null || echo "WITH_GMS ga diset di device tree"

# yg ini wajib ada, ga ada = pasti gagal
for p in $D/lineage_RMX2020.mk kernel/realme/RMX2020/Makefile \
         vendor/realme/RMX2020/RMX2020-vendor.mk; do
  [ -e "$p" ] || { echo "MISSING: $p"; exit 1; }
done
# yg ini warning aja, path/namanya bisa beda antar branch
for p in vendor/realme/RMX2020-ims/RMX2020-ims.mk \
         hardware/mediatek/frameworks/mediatek-frameworks.mk \
         device/mediatek/sepolicy_vndr/SEPolicy.mk \
         prebuilts/clang/host/linux-x86/clang-r547379; do
  [ -e "$p" ] || echo "WARN ga ketemu: $p"
done
ls prebuilts/clang/host/linux-x86/ 2>/dev/null | tail -5

# egistec: gagal cepet di sini daripada mati di tengah build
echo "=== egistec ==="
grep -rn egistec $D --include='*.mk' --include='*.bp' 2>/dev/null | head -20
if grep -rqs 'inherit-product.*hardware/egistec' $D --include='*.mk' \
   && [ ! -d hardware/egistec/fingerprint ]; then
  echo "MISSING: hardware/egistec/fingerprint dibutuhin device tree tapi ga ada di source"
  exit 1
fi

grep -rn TARGET_OTA_ASSERT_DEVICE $D/*.mk 2>/dev/null
sed -i 's/^TARGET_OTA_ASSERT_DEVICE.*/TARGET_OTA_ASSERT_DEVICE := RMX2020,RMX2027/' $D/BoardConfig.mk 2>/dev/null
grep -rl '^ro.lunaris.maintainer=' $D 2>/dev/null | while read f; do
  echo "maintainer prop: $f"
  sed -i "s/^ro.lunaris.maintainer=.*/ro.lunaris.maintainer=$MAINTAINER/" "$f"
done
sed -i 's/^WITH_GMS.*:=.*/WITH_GMS := false/' $D/*.mk
export WITH_GMS=false
. build/envsetup.sh
lunch lineage_RMX2020-bp4a-userdebug || exit 1
m bacon || exit 1
ls -lh out/target/product/RMX2020/*.zip
