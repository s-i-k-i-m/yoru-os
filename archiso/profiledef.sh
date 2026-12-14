#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="yoruos"
iso_label="YORUOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="YoruOS Project <https://github.com/yoruos/yoruos>"
iso_application="YoruOS // Ninomae-Shell Hyprland Live & Install ISO (NVIDIA Ready)"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/sudoers.d"]="0:0:0750"
  ["/etc/sudoers.d/yoru-wheel"]="0:0:0440"
  ["/usr/local/bin/yoru-live-setup"]="0:0:0755"
  ["/usr/local/bin/yoru-terminal"]="0:0:0755"
  ["/usr/local/bin/yoru-nvidia"]="0:0:0755"
  ["/usr/local/bin/yoru-install"]="0:0:0755"
)
