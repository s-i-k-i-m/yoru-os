#!/usr/bin/env bash
# ==============================================================================
# >_ YoruOS — Standalone Hacker Hyprland + NVIDIA Installer for Existing Arch Linux
# ==============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
AIROOTFS="${REPO_ROOT}/archiso/airootfs"

if [ "$EUID" -eq 0 ]; then
    echo "Please run this script as your normal user (it will invoke sudo when needed)."
    exit 1
fi

GPU_ARG="${1:-}"
if [ -z "$GPU_ARG" ]; then
    echo "Select GPU profile for this Arch system:"
    echo "  [1] Auto-Detect GPU (Recommended)"
    echo "  [2] Dedicated NVIDIA GPU (nvidia-open + KMS + Wayland Env)"
    echo "  [3] Hybrid Laptop (iGPU + NVIDIA PRIME)"
    echo "  [4] AMD / Intel / VM (Mesa only)"
    read -r -p "Choice [1]: " choice
    case "${choice:-1}" in
        2) GPU_ARG="nvidia" ;;
        3) GPU_ARG="hybrid" ;;
        4) GPU_ARG="mesa" ;;
        *) GPU_ARG="auto" ;;
    esac
fi

echo "[YORU-RICE] Installing Hacker Hyprland desktop packages..."
PACKAGES=(
    hyprland hyprlock hypridle hyprpicker hyprpolkitagent
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    sddm waybar rofi swaync awww foot kitty
    grim slurp swappy wl-clipboard cliphist
    brightnessctl pamixer playerctl pavucontrol libnotify
    thunar thunar-archive-plugin thunar-volman tumbler gvfs file-roller
    imv mpv nwg-look breeze-gtk papirus-icon-theme capitaine-cursors
    noto-fonts noto-fonts-cjk noto-fonts-emoji ttf-jetbrains-mono-nerd ttf-fira-code otf-font-awesome
    zsh zsh-autosuggestions zsh-syntax-highlighting starship fastfetch btop eza bat ripgrep jq
    qt5-wayland qt6-wayland qt6-5compat qt5ct qt6ct pciutils
)

if [ "$GPU_ARG" = "nvidia" ] || [ "$GPU_ARG" = "hybrid" ] || { [ "$GPU_ARG" = "auto" ] && lspci -nn | grep -qi '10de:'; }; then
    echo "[YORU-RICE] Adding NVIDIA Open Kernel & Wayland packages..."
    PACKAGES+=(nvidia-open nvidia-utils nvidia-settings nvidia-prime egl-wayland egl-wayland2 libva-nvidia-driver)
fi

sudo pacman -Syu --needed --noconfirm "${PACKAGES[@]}"

BACKUP_DIR="${HOME}/.config-yoru-backup-$(date +%Y%m%d_%H%M%S)"
echo "[YORU-RICE] Backing up existing ~/.config to ${BACKUP_DIR}..."
mkdir -p "$BACKUP_DIR"
for item in hypr waybar rofi swaync kitty fastfetch btop gtk-3.0 gtk-4.0 qt5ct qt6ct starship.toml; do
    if [ -e "${HOME}/.config/${item}" ]; then
        cp -a "${HOME}/.config/${item}" "${BACKUP_DIR}/"
    fi
done

echo "[YORU-RICE] Installing YoruOS hacker assets, SDDM theme, and helper scripts..."
sudo mkdir -p /usr/share/yoruos /usr/share/sddm/themes /etc/sddm.conf.d
sudo rm -rf /usr/share/yoruos/* /usr/share/sddm/themes/yoru-cyberpunk
sudo cp -a "${AIROOTFS}/usr/share/yoruos/." /usr/share/yoruos/
sudo cp -a "${AIROOTFS}/usr/share/sddm/themes/yoru-hacker" /usr/share/sddm/themes/
sudo cp -a "${AIROOTFS}/etc/sddm.conf.d/10-yoruos.conf" /etc/sddm.conf.d/
sudo cp -a "${AIROOTFS}/usr/local/bin/yoru-"* /usr/local/bin/
sudo chmod +x /usr/local/bin/yoru-*
sudo cp -a "${AIROOTFS}/usr/share/applications/yoru-"*.desktop /usr/share/applications/

echo "[YORU-RICE] Applying user dotfiles..."
mkdir -p "${HOME}/.config" "${HOME}/Pictures/Screenshots" "${HOME}/Pictures/Wallpapers"
cp -a "${AIROOTFS}/etc/skel/.config/." "${HOME}/.config/"
cp -a "${AIROOTFS}/etc/skel/.zshrc" "${HOME}/.zshrc"
cp -a "${AIROOTFS}/etc/skel/.zprofile" "${HOME}/.zprofile"
chmod +x "${HOME}/.config/hypr/scripts/"* "${HOME}/.config/waybar/scripts/"*

if command -v systemd-detect-virt >/dev/null 2>&1 && systemd-detect-virt --quiet; then
    printf "hl.config({\n    cursor = {\n        no_hardware_cursors = true,\n    },\n})\n" > "${HOME}/.config/hypr/conf/vm.lua"
fi

echo "[YORU-RICE] Applying GPU profile (${GPU_ARG})..."
sudo yoru-nvidia --apply "$GPU_ARG" --target / --user "$USER"
if [ "$GPU_ARG" = "nvidia" ] || [ "$GPU_ARG" = "hybrid" ] || lspci -nn | grep -qi '10de:'; then
    sudo mkinitcpio -P || true
    [ -f /boot/grub/grub.cfg ] && sudo grub-mkconfig -o /boot/grub/grub.cfg || true
fi

sudo systemctl enable sddm.service NetworkManager.service 2>/dev/null || true

echo ""
echo ">_ YoruOS Hacker Hyprland + GPU config installed! Reboot to load kernel/SDDM changes."
