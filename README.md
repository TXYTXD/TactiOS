# TactiOS — Built for Play

Gaming Linux focused on **Minecraft Java Edition**, with a dark KDE Plasma desktop.
Based on Ubuntu 24.04 LTS.

## Download

**Easiest (Windows):** download [`GET-TactiOS.bat`](https://raw.githubusercontent.com/TXYTXD/TactiOS/main/GET-TactiOS.bat) (right-click → Save link as) and double-click it.
It downloads the 14 pieces in [`iso/`](iso), joins them into the ISO and checks it. If your internet drops, run it again — finished pieces are kept.

**Manual:** download all 14 files in [`iso/`](iso) and join them in order (Windows: `copy /b` them together; Linux/Mac: `cat TactiOS-1.0.1-Lite.iso.*.part > TactiOS-1.0.1-Lite-amd64.iso`).
SHA-256: `3944b670d77993858739f2c503cf24ed7c3a1221fe253870e0f5ada7d7c898ed`

## Install

1. Write the ISO to a USB stick (8 GB+) with [Rufus](https://rufus.ie). Choose "ISO mode" if asked.
2. Boot from the USB (boot menu: F12 / F11 / F8 / Esc — on a Mac hold Option).
3. Choose **Try or Install TactiOS**. Black screen with only a cursor? Press **Ctrl+Alt+F2**.
4. Connect to the internet and double-click **Install TactiOS**.
   ⚠️ "Erase disk" deletes everything on that disk.

## What's inside

- KDE Plasma desktop, dark TactiOS theme
- **Minecraft (Java Edition)** icon — installs Prism Launcher from Flathub on first run, tuned RAM + GameMode
- **Steam** icon — installs Steam on first run
- GameMode, MangoHud, Vulkan (Mesa), zram swap and gaming sysctl tweaks
- **TactiOS Driver Setup** for NVIDIA drivers
- English and Greek

## Known issues (1.0.1 Lite)

- Old MacBooks with Broadcom Wi-Fi: connect a cable once and run
  `sudo apt update; sudo apt install -y firmware-b43-installer`, then restart.
- If the clock is wrong, run `sudo apt install -y systemd-timesyncd && sudo timedatectl set-ntp true`.
