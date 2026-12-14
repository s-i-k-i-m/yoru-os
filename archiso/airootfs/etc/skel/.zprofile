# Fallback TTY1 auto-start if display manager is disabled
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
    if ! systemctl is-active --quiet display-manager.service 2>/dev/null; then
        exec start-hyprland 2>/dev/null || exec Hyprland
    fi
fi
