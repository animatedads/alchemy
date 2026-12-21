#!/bin/sh
# Build qemu-umi: QEMU 8.2.2 cut to x86_64-softmmu, pc-i440fx only,
# pc-dimm + isa-debug-exit/debugcon retained. Architecture: Tom Dyer.
# Build: Muse (Muse Spark 1.3), 2026-12-15.
set -eu
QEMU_VER=8.2.2
QEMU_SHA256=847346c1b82c1a54b2c38f6edbd85549edeb17430b7d4d3da12620e2962bc4f3
[ -f qemu-$QEMU_VER.tar.xz ] || curl -LO https://download.qemu.org/qemu-$QEMU_VER.tar.xz
echo "$QEMU_SHA256  qemu-$QEMU_VER.tar.xz" | sha256sum -c -
[ -d qemu-$QEMU_VER ] || tar xf qemu-$QEMU_VER.tar.xz
cp umi.mak qemu-$QEMU_VER/configs/devices/x86_64-softmmu/umi.mak
# PIIX hard-selects USB_UHCI; qemu-umi has no USB. Drop the select (Claude REQ-00011903).
sed -i '/select USB_UHCI/d' qemu-$QEMU_VER/hw/isa/Kconfig
mkdir -p build-umi && cd build-umi
../qemu-$QEMU_VER/configure \
  --target-list=x86_64-softmmu \
  --without-default-features --without-default-devices \
  --with-devices-x86_64=umi \
  --enable-kvm --enable-tcg \
  --disable-docs --disable-guest-agent --disable-tools \
  --disable-install-blobs --enable-strip
ninja qemu-system-x86_64
cp qemu-system-x86_64 ../qemu-umi
strip ../qemu-umi
cd ..
./qemu-umi --version
./qemu-umi -device help 2>&1 | grep -E 'isa-debug-exit|isa-debugcon|pc-dimm'
echo "Note: run with -L qemu-$QEMU_VER/pc-bios so SeaBIOS/multiboot_dma.bin are found."
# Firmware: pc-bios/ in this package holds bios-256k.bin, multiboot_dma.bin,
# kvmvapic.bin, multiboot.bin from the 8.2.2 tree. Run: ./qemu-umi -L pc-bios ...
