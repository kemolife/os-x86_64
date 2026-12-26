#!/usr/bin/env bash
# Build kernel -> stage ISO tree -> make ISO -> install Limine BIOS stage -> boot in QEMU.
# Runs inside the os-x86 container (see Dockerfile). LIMINE_DIR is set there.
set -euo pipefail

LIMINE_DIR="${LIMINE_DIR:-/opt/limine}"
KERNEL=target/x86_64-os/debug/os-x86_64
ISO_ROOT=iso_root
ISO=os.iso

echo ">>> building kernel"
cargo build

echo ">>> staging ISO tree"
rm -rf "$ISO_ROOT"
mkdir -p "$ISO_ROOT/boot/limine" "$ISO_ROOT/EFI/BOOT"
cp "$KERNEL" "$ISO_ROOT/boot/myos"
cp boot/limine.conf "$ISO_ROOT/boot/limine/limine.conf"
cp "$LIMINE_DIR"/limine-bios.sys \
   "$LIMINE_DIR"/limine-bios-cd.bin \
   "$LIMINE_DIR"/limine-uefi-cd.bin "$ISO_ROOT/boot/limine/"
cp "$LIMINE_DIR"/BOOTX64.EFI "$LIMINE_DIR"/BOOTIA32.EFI "$ISO_ROOT/EFI/BOOT/"

echo ">>> building ISO"
xorriso -as mkisofs -R -r -J \
    -b boot/limine/limine-bios-cd.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -hfsplus -apm-block-size 2048 \
    --efi-boot boot/limine/limine-uefi-cd.bin \
    -efi-boot-part --efi-boot-image --protective-msdos-label \
    "$ISO_ROOT" -o "$ISO" 2>/dev/null

echo ">>> installing Limine BIOS stage"
"$LIMINE_DIR"/limine bios-install "$ISO"

# Base QEMU flags. DEBUG=1 adds exception/reset logging to qemu.log (keeps
# serial output clean). GDB=1 freezes at power-on for a remote gdb on :1234.
QEMU_FLAGS=(-cdrom "$ISO" -m 128M -serial stdio -display none -no-reboot)
if [ "${DEBUG:-0}" = "1" ]; then
    QEMU_FLAGS+=(-d int,cpu_reset -D qemu.log)
    echo ">>> DEBUG on: exceptions/resets -> qemu.log"
fi
if [ "${GDB:-0}" = "1" ]; then
    QEMU_FLAGS+=(-s -S)
    echo ">>> GDB on: frozen, waiting for gdb on :1234"
fi

echo ">>> booting (Ctrl-C to quit QEMU)"
exec qemu-system-x86_64 "${QEMU_FLAGS[@]}"
