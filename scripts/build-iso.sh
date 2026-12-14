#!/usr/bin/env bash
# ==============================================================================
# 夜 YoruOS — Archiso ISO Builder Script (Arch Linux / WSL2 Arch / Docker)
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SRC_PROFILE="${REPO_ROOT}/archiso"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/out}"
BUILD_ROOT="${BUILD_ROOT:-/tmp/yoruos-build}"
STAGED_PROFILE="${BUILD_ROOT}/profile"
WORK_DIR="${BUILD_ROOT}/work"

if [ "$EUID" -ne 0 ]; then
    echo "Error: mkarchiso requires root privileges. Re-run with sudo:"
    echo "  sudo $0 $*"
    exit 1
fi

if ! command -v mkarchiso >/dev/null 2>&1; then
    echo "[YORU-BUILD] mkarchiso not found. Installing archiso..."
    pacman -Sy --noconfirm --needed archiso dos2unix
fi

if [ ! -f "${SRC_PROFILE}/profiledef.sh" ]; then
    echo "Error: archiso profile not found at ${SRC_PROFILE}"
    exit 1
fi

echo "[YORU-BUILD] Cleaning previous build staging directory..."
rm -rf "${BUILD_ROOT}"
mkdir -p "${STAGED_PROFILE}" "${WORK_DIR}" "${OUT_DIR}"

echo "[YORU-BUILD] Staging archiso profile to ${STAGED_PROFILE}..."
cp -a "${SRC_PROFILE}/." "${STAGED_PROFILE}/"
rm -f "${STAGED_PROFILE}/ninomae-overlay.tar.zst"

# Normalize Windows CRLF -> LF on text configuration files and scripts without touching binary assets
echo "[YORU-BUILD] Normalizing line endings on scripts and config files..."
while IFS= read -r -d '' f; do
    if grep -Iq . "$f" 2>/dev/null; then
        sed -i 's/\r$//' "$f"
    fi
done < <(find "${STAGED_PROFILE}" -type f -print0)

# Unpack Ninomae-Shell overlay directly onto Linux staging tree (preserves all symlinks & permissions)
if [ -f "${SRC_PROFILE}/ninomae-overlay.tar.zst" ]; then
    echo "[YORU-BUILD] Unpacking ninomae-overlay.tar.zst into staged airootfs..."
    tar -I zstd -xpf "${SRC_PROFILE}/ninomae-overlay.tar.zst" -C "${STAGED_PROFILE}/airootfs"
fi

# Stage prebuilt Ninomae Python 3.14 venv (/opt/ninomae-venv) for offline color/region scripts
VENV_DST="${STAGED_PROFILE}/airootfs/opt/ninomae-venv"
if [ -x /opt/ninomae-venv/bin/python ] && /opt/ninomae-venv/bin/python -c "import materialyoucolor, PIL, numpy, cv2; cv2.ximgproc" 2>/dev/null; then
    echo "[YORU-BUILD] Copying prebuilt /opt/ninomae-venv..."
    mkdir -p "$(dirname "$VENV_DST")"
    cp -a /opt/ninomae-venv "$VENV_DST"
else
    echo "[YORU-BUILD] Building /opt/ninomae-venv inside staged airootfs..."
    mkdir -p "$(dirname "$VENV_DST")"
    python3 -m venv "$VENV_DST"
    "$VENV_DST/bin/python" -m pip install --no-cache-dir --upgrade pip
    "$VENV_DST/bin/python" -m pip install --no-cache-dir materialyoucolor pillow numpy opencv-contrib-python-headless
fi

# Preserve +x permissions across mkarchiso's `cp --no-preserve=ownership,mode`
echo "[YORU-BUILD] Recording executable file_permissions for Ninomae-Shell & venv..."
STAGED_PROFILE="$STAGED_PROFILE" python3 - <<'PY' >> "${STAGED_PROFILE}/profiledef.sh"
import os

root = os.path.join(os.environ["STAGED_PROFILE"], "airootfs")
scan_dirs = [os.path.join(root, "etc/skel"), os.path.join(root, "opt/ninomae-venv")]
print("\n# Auto-generated executable permissions preserved across mkarchiso copy")
for base in scan_dirs:
    if not os.path.isdir(base):
        continue
    for dirpath, _, filenames in os.walk(base, followlinks=False):
        for fn in sorted(filenames):
            full = os.path.join(dirpath, fn)
            if os.path.islink(full) or not os.path.isfile(full):
                continue
            mode = os.stat(full).st_mode
            if mode & 0o111:
                rel = "/" + os.path.relpath(full, root).replace("\\", "/")
                escaped = rel.replace("'", "'\\''")
                print(f"file_permissions['{escaped}']='0:0:0755'")
PY

# Ensure executable permissions on staged scripts
chmod +x "${STAGED_PROFILE}/profiledef.sh"
chmod +x "${STAGED_PROFILE}/airootfs/usr/local/bin/"*

# Pre-seed /etc/localtime and mask systemd-firstboot so live ISO boots straight into SDDM without prompts
ln -sf /usr/share/zoneinfo/UTC "${STAGED_PROFILE}/airootfs/etc/localtime"

# Create Linux systemd symlinks safely inside Linux staging tree
SYS_DIR="${STAGED_PROFILE}/airootfs/etc/systemd/system"
mkdir -p "${SYS_DIR}/multi-user.target.wants" "${SYS_DIR}/bluetooth.target.wants"
ln -sf /dev/null "${SYS_DIR}/systemd-firstboot.service"
ln -sf /usr/lib/systemd/system/sddm.service "${SYS_DIR}/display-manager.service"
ln -sf /usr/lib/systemd/system/NetworkManager.service "${SYS_DIR}/multi-user.target.wants/NetworkManager.service"
ln -sf /usr/lib/systemd/system/systemd-timesyncd.service "${SYS_DIR}/multi-user.target.wants/systemd-timesyncd.service"
ln -sf /usr/lib/systemd/system/power-profiles-daemon.service "${SYS_DIR}/multi-user.target.wants/power-profiles-daemon.service"
ln -sf /usr/lib/systemd/system/bluetooth.service "${SYS_DIR}/bluetooth.target.wants/bluetooth.service"
ln -sf /etc/systemd/system/yoruos-live-setup.service "${SYS_DIR}/multi-user.target.wants/yoruos-live-setup.service"

echo "[YORU-BUILD] Building YoruOS bootable ISO with mkarchiso..."
mkarchiso -v -w "${WORK_DIR}" -o "${OUT_DIR}" "${STAGED_PROFILE}"

ISO_FILE=$(ls -1t "${OUT_DIR}"/yoruos-*.iso 2>/dev/null | head -n1 || true)
if [ -n "$ISO_FILE" ] && [ -f "$ISO_FILE" ]; then
    (cd "${OUT_DIR}" && sha256sum "$(basename "$ISO_FILE")" > "$(basename "$ISO_FILE").sha256")
    if [ "${KEEP_WORK:-0}" != "1" ]; then
        echo "[YORU-BUILD] Cleaning temporary staging directory ${BUILD_ROOT} to reclaim disk space..."
        rm -rf "${BUILD_ROOT}"
    fi
    echo ""
    echo "========================================================================"
    echo "  夜 YoruOS ISO Build Complete!"
    echo "  ISO    : ${ISO_FILE}"
    echo "  SHA256 : ${ISO_FILE}.sha256"
    echo "========================================================================"
else
    echo "Error: mkarchiso finished but no yoruos-*.iso was found in ${OUT_DIR}."
    exit 1
fi
