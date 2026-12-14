#!/usr/bin/env bash
# ==============================================================================
# 夜 YoruOS — QEMU UEFI/BIOS Test Launcher
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
OUT_DIR="${REPO_ROOT}/out"

ISO_FILE="${1:-$(ls -1t "${OUT_DIR}"/yoruos-*.iso 2>/dev/null | head -n1 || true)}"
if [ -z "$ISO_FILE" ] || [ ! -f "$ISO_FILE" ]; then
    echo "Error: No yoruos-*.iso found in ${OUT_DIR}. Run scripts/build-iso.sh first."
    exit 1
fi

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "Error: qemu-system-x86_64 not installed."
    exit 1
fi

KVM_ARGS=()
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    KVM_ARGS=(-enable-kvm -cpu host)
else
    KVM_ARGS=(-cpu max)
fi

OVMF_ARGS=()
for ovmf in \
    /usr/share/edk2/x64/OVMF_CODE.4m.fd \
    /usr/share/edk2/x64/OVMF_CODE.fd \
    /usr/share/OVMF/OVMF_CODE_4M.fd \
    /usr/share/OVMF/OVMF_CODE.fd; do
    if [ -f "$ovmf" ]; then
        OVMF_ARGS=(-drive "if=pflash,format=raw,readonly=on,file=${ovmf}")
        break
    fi
done

echo "[YORU-QEMU] Booting ${ISO_FILE}..."
exec qemu-system-x86_64 \
    "${KVM_ARGS[@]}" \
    "${OVMF_ARGS[@]}" \
    -m 4096 \
    -smp 4 \
    -vga virtio \
    -display gtk,gl=on \
    -audiodev pa,id=snd0 -device ich9-intel-hda -device hda-output,audiodev=snd0 \
    -net nic,model=virtio-net-pci -net user \
    -cdrom "$ISO_FILE" \
    -boot d
