# >_ YoruOS — Ninomae-Shell Hyprland Edition (Arch Linux + Dedicated NVIDIA)

یک سیستم‌عامل اختصاصی بر پایه **Arch Linux (`archiso`)** و **Hyprland (Lua)** با تم و دسکتاپ **دقیقاً مطابق [`Doctoena/Ninomae-Shell`](https://github.com/Doctoena/Ninomae-Shell)**، مجهز به **پشتیبانی اختصاصی GPU انویدیا**، **نصب‌کننده دیسک آفلاین (`yoru-install`)** و **ترمینال پایدار (`yoru-terminal`)**.

---

## ویژگی‌های کلیدی

- **پوسته و تم کامل `Ninomae-Shell` (Material 3 / Matugen / Quickshell)**:
  - **Quickshell (`Ninomae`)** به‌همراه پلاگین‌های بومی C++/QML کامپایل‌شده (`Ninomae.Blobs` و `Ninomae.Particles`).
  - تولید خودکار رنگ‌های **Matugen** (`material_colors.scss`, `scheme.json`, `colors.json`)، تم **GTK 3/4 (`adw-gtk3-dark`)**، **Qt6 / Kvantum (`MaterialAdw`)**، **Fuzzel**، **Btop**، **Fish / Foot / Kitty**، آیکون‌های **Ninomae-Icons-accent** و اشاره‌گر **Ninomae-Cursor-accent**.
  - **SDDM `Ninomae` Theme**: صفحه ورود Material 3 هماهنگ با والپیپر و پالت رنگ سیستم (همگام‌سازی خودکار هنگام تغییر والپیپر).
- **پشتیبانی اختصاصی GPU انویدیا (`yoru-nvidia` و `yoru-install`)**:
  - شامل درایورهای رسمی `nvidia-open`، `nvidia-utils`، `nvidia-settings`، `nvidia-prime`، `egl-wayland`، `egl-wayland2` و `libva-nvidia-driver`.
  - تشخیص خودکار **Dedicated NVIDIA**، **Hybrid Laptop (Intel/AMD + RTX Optimus)** و **Mesa / VM** در بوت زنده (`yoru-live-setup`) و منوی انتخاب پروفایل GPU درون نصب‌کننده **`yoru-install`**.
- **ترمینال پایدار بدون کرش (`yoru-terminal`)**:
  - استفاده از `foot` بومی Wayland (هماهنگ با رنگ‌های Matugen) و پشتیبانی از `kitty` در کنار آن، همراه با رندر نرم‌افزاری خودکار در ماشین‌های مجازی تا ترمینال با `Super + Return` هرگز درجا بسته نشود.

---

## اطلاعات محیط زنده و کلیدهای سریع (چیدمان استاندارد QWERTY)

- **نام کاربری / رمز عبور زنده:** `yoru` / `yoru`
- **ترمینال:** `Super + Return` (`yoru-terminal` / `foot`)
- **لانچر و جستجو (Overview):** `Super + D`
- **سایدبار راست (Control Centre / Quick Toggles):** `Super + S`
- **تنظیمات کامل Ninomae:** `Super + G`
- **راهنمای همه کلیدهای میانبر:** `Super + [`
- **مدیریت فایل (`Nautilus`):** `Super + R`
- **بستن پنجره فعال:** `Super + X`
- **مخفی/نمایش دادن نوار بالا:** `Super + C`
- **منوی خاموش/ریستارت:** `Ctrl + Alt + Delete`
- **راه‌اندازی تنظیم دستی GPU / NVIDIA:** `sudo yoru-nvidia` (یا جستجوی `NVIDIA` در لانچر)
- **نصب روی دیسک:** `sudo yoru-install` (یا جستجوی `Install YoruOS` در لانچر)

---

## ساخت فایل ISO از ویندوز (WSL2 Arch)

```powershell
.\scripts\build-iso.ps1 -Mode wsl -WslDistro yoruos-arch
```

یا مستقیم درون لینوکس:
```bash
sudo ./scripts/build-iso.sh
```

خروجی نهایی `.iso` و `.sha256` در پوشه `out/` ذخیره می‌شود.
