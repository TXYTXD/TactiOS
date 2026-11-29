#!/bin/bash
# TactiOS customization — applied to the chroot at $1
set -e
C=${1:-/build/chroot}
ART=/build/art

# ---------- Branding ----------
rm -f $C/etc/os-release $C/usr/lib/os-release
cat > $C/usr/lib/os-release <<'EOF'
PRETTY_NAME="TactiOS 1.0 (Strike)"
NAME="TactiOS"
VERSION_ID="1.0"
VERSION="1.0 (Strike)"
VERSION_CODENAME=noble
ID=ubuntu
ID_LIKE=debian
HOME_URL="https://ubuntu.com/"
SUPPORT_URL="https://help.ubuntu.com/"
BUG_REPORT_URL="https://bugs.launchpad.net/ubuntu/"
UBUNTU_CODENAME=noble
LOGO=tactios
EOF
ln -sf ../usr/lib/os-release $C/etc/os-release
cat > $C/etc/lsb-release <<'EOF'
DISTRIB_ID=Ubuntu
DISTRIB_RELEASE=24.04
DISTRIB_CODENAME=noble
DISTRIB_DESCRIPTION="TactiOS 1.0 (Strike)"
EOF
echo "TactiOS 1.0 \n \l" > $C/etc/issue
echo "tactios" > $C/etc/hostname

mkdir -p $C/usr/share/tactios $C/usr/share/pixmaps
cp $ART/wallpaper.png $ART/logo-512.png $ART/logo.svg $C/usr/share/tactios/
cp $ART/logo-512.png $C/usr/share/pixmaps/tactios.png
for s in 48 64 128 256 512; do
  mkdir -p $C/usr/share/icons/hicolor/${s}x${s}/apps
  cp $ART/logo-$s.png $C/usr/share/icons/hicolor/${s}x${s}/apps/tactios.png
done
mkdir -p $C/usr/share/icons/hicolor/scalable/apps; cp $ART/logo.svg $C/usr/share/icons/hicolor/scalable/apps/tactios.svg

# Wallpaper package + make it the Plasma default (replace "Next" images)
mkdir -p $C/usr/share/wallpapers/TactiOS/contents/images
cp $ART/wallpaper.png $C/usr/share/wallpapers/TactiOS/contents/images/3840x2160.png
cat > $C/usr/share/wallpapers/TactiOS/metadata.json <<'EOF'
{"KPlugin":{"Id":"TactiOS","Name":"TactiOS","Authors":[{"Name":"TactiOS"}],"License":"CC-BY-SA-4.0"}}
EOF
for d in images images_dark; do
  for f in $C/usr/share/wallpapers/Next/contents/$d/*; do cp $ART/wallpaper.png "$f"; done
done
cp $ART/wallpaper.png $C/usr/share/wallpapers/Next/contents/screenshot.png

# ---------- Desktop defaults (dark, Papirus, teal accent) ----------
mkdir -p $C/etc/xdg
cat > $C/etc/xdg/kdeglobals <<'EOF'
[General]
ColorScheme=BreezeDark
AccentColor=46,230,197
font=Noto Sans,10,-1,5,50,0,0,0,0,0
fixed=Noto Sans Mono,10,-1,5,50,0,0,0,0,0

[Icons]
Theme=Papirus-Dark

[KDE]
LookAndFeelPackage=org.kde.breezedark.desktop
SingleClick=false
AnimationDurationFactor=0.5
EOF
cat > $C/etc/xdg/plasmarc <<'EOF'
[Theme]
name=breeze-dark
EOF
cat > $C/etc/xdg/kwinrc <<'EOF'
[Plugins]
blurEnabled=true
kwin4_effect_translucencyEnabled=false

[Compositing]
LatencyPolicy=Low
AllowTearing=true

[Windows]
BorderlessMaximizedWindows=false
EOF
cat > $C/etc/xdg/ksplashrc <<'EOF'
[KSplash]
Engine=none
Theme=None
EOF
cat > $C/etc/xdg/kcminputrc <<'EOF'
[Mouse]
XLbInptAccelProfileFlat=true
X11LibInputXAccelProfileFlat=true
EOF
cat > $C/etc/xdg/baloofilerc <<'EOF'
[Basic Settings]
Indexing-Enabled=false
EOF

# GTK apps (Steam etc.) dark too
mkdir -p $C/etc/skel/.config/gtk-3.0 $C/etc/skel/.config/gtk-4.0
for v in 3.0 4.0; do cat > $C/etc/skel/.config/gtk-$v/settings.ini <<'EOF'
[Settings]
gtk-theme-name=Breeze-Dark
gtk-icon-theme-name=Papirus-Dark
gtk-application-prefer-dark-theme=true
gtk-font-name=Noto Sans 10
EOF
done

# One-time per-user setup at first login (applies look & feel, wallpaper, cleans live icons)
cat > $C/usr/local/bin/tactios-user-setup <<'EOF'
#!/bin/bash
STAMP="$HOME/.config/tactios-setup-done"
if ! grep -q "boot=casper" /proc/cmdline; then
  rm -f "$HOME/Desktop/install-tactios.desktop"
fi
[ -f "$STAMP" ] && exit 0
sleep 4
plasma-apply-lookandfeel -a org.kde.breezedark.desktop >/dev/null 2>&1
plasma-apply-colorscheme BreezeDark >/dev/null 2>&1
plasma-apply-wallpaperimage /usr/share/tactios/wallpaper.png >/dev/null 2>&1
kwriteconfig5 --file kdeglobals --group Icons --key Theme Papirus-Dark
kwriteconfig5 --file kdeglobals --group General --key AccentColor "46,230,197"
kwriteconfig5 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image /usr/share/tactios/wallpaper.png
mkdir -p "$HOME/.config"; touch "$STAMP"
EOF
chmod +x $C/usr/local/bin/tactios-user-setup
mkdir -p $C/etc/xdg/autostart
cat > $C/etc/xdg/autostart/tactios-user-setup.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=TactiOS user setup
Exec=/usr/local/bin/tactios-user-setup
OnlyShowIn=KDE;
NoDisplay=true
X-KDE-autostart-phase=2
EOF

# SDDM login screen
cat > $C/usr/share/sddm/themes/breeze/theme.conf.user <<'EOF'
[General]
background=/usr/share/tactios/wallpaper.png
type=image
EOF
mkdir -p $C/etc/sddm.conf.d
cat > $C/etc/sddm.conf.d/10-tactios.conf <<'EOF'
[Theme]
Current=breeze
CursorTheme=breeze_cursors
EOF

# ---------- Gaming tweaks ----------
cat > $C/etc/sysctl.d/99-tactios-gaming.conf <<'EOF'
# Big map count: needed by many games (and helps heavily modded Minecraft)
vm.max_map_count = 2147483642
# Keep games in RAM, use zram swap only under pressure
vm.swappiness = 10
vm.vfs_cache_pressure = 50
# Avoid split-lock slowdowns in some games
kernel.split_lock_mitigate = 0
# Faster network for online play
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_fastopen = 3
EOF
echo tcp_bbr > $C/etc/modules-load.d/bbr.conf
cat > $C/etc/default/zramswap <<'EOF'
ALGO=zstd
PERCENT=50
PRIORITY=100
EOF
mkdir -p $C/etc/systemd/system.conf.d
cat > $C/etc/systemd/system.conf.d/10-tactios.conf <<'EOF'
[Manager]
DefaultTimeoutStopSec=10s
DefaultLimitNOFILE=1024:1048576
EOF
cat > $C/etc/security/limits.d/90-tactios.conf <<'EOF'
* hard nofile 1048576
EOF
cat > $C/etc/gamemode.ini <<'EOF'
[general]
renice=10
softrealtime=auto
inhibit_screensaver=1
[cpu]
park_cores=no
pin_cores=no
[gpu]
apply_gpu_optimisations=0
EOF
# Steam / Vulkan-friendly env
cat > $C/etc/environment.d/90-tactios.conf <<'EOF'
MANGOHUD_CONFIG=fps,frametime,gpu_temp,cpu_temp,ram,position=top-left,font_size=20
EOF

# ---------- Minecraft: Prism Launcher via Flathub ----------
cat > $C/usr/local/sbin/tactios-firstboot <<'EOF'
#!/bin/bash
# Installs Prism Launcher (Minecraft Java Edition) from Flathub once the PC is online.
STAMP=/var/lib/tactios/prism-installed
[ -f $STAMP ] && exit 0
mkdir -p /var/lib/tactios
for i in $(seq 1 30); do
  getent hosts dl.flathub.org >/dev/null && break
  sleep 10
done
flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || exit 1
flatpak install --system -y --noninteractive flathub org.prismlauncher.PrismLauncher || exit 1
touch $STAMP
EOF
chmod +x $C/usr/local/sbin/tactios-firstboot
cat > $C/etc/systemd/system/tactios-firstboot.service <<'EOF'
[Unit]
Description=TactiOS: install Minecraft launcher (Prism Launcher) when online
Wants=network-online.target
After=network-online.target
ConditionPathExists=!/var/lib/tactios/prism-installed

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/tactios-firstboot
Restart=on-failure
RestartSec=120
Nice=10

[Install]
WantedBy=multi-user.target
EOF
ln -sf /etc/systemd/system/tactios-firstboot.service $C/etc/systemd/system/multi-user.target.wants/tactios-firstboot.service

# Minecraft launcher wrapper: opens Prism (with tuned defaults); installs it first if needed
cat > $C/usr/local/bin/tactios-minecraft <<'EOF'
#!/bin/bash
APP=org.prismlauncher.PrismLauncher
if ! flatpak info $APP >/dev/null 2>&1; then
  konsole --hide-menubar -p tabtitle="Installing Minecraft launcher" -e bash -c '
    echo "TactiOS — installing Prism Launcher (Minecraft Java Edition) from Flathub..."
    echo "You need an internet connection. Enter your password if asked."; echo
    flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    if flatpak install --system -y flathub '"$APP"'; then echo; echo "Done! Starting launcher..."; sleep 2
    else echo; echo "Install failed — check your internet connection and try again."; read -p "Press Enter to close"; exit 1; fi'
  flatpak info $APP >/dev/null 2>&1 || exit 1
fi
# First run: pre-tune Prism for performance (RAM, GameMode, sensible JVM flags)
CFGDIR="$HOME/.var/app/$APP/data/PrismLauncher"
if [ ! -f "$CFGDIR/prismlauncher.cfg" ]; then
  mkdir -p "$CFGDIR"
  RAM_MB=$(awk '/MemTotal/{print int($2/1024)}' /proc/meminfo)
  MAX=$(( RAM_MB / 2 )); [ $MAX -gt 8192 ] && MAX=8192; [ $MAX -lt 2048 ] && MAX=2048
  cat > "$CFGDIR/prismlauncher.cfg" <<CFG
[General]
ConfigVersion=1.2
ApplicationTheme=dark
IconTheme=pe_colored
MaxMemAlloc=$MAX
MinMemAlloc=1024
EnableFeralGamemode=true
JvmArgs=-XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch -XX:G1NewSizePercent=30 -XX:G1MaxNewSizePercent=40 -XX:G1HeapRegionSize=8M -XX:G1ReservePercent=20 -XX:InitiatingHeapOccupancyPercent=15
AutomaticJavaDownload=true
AutomaticJavaSwitch=true
CFG
fi
exec flatpak run $APP "$@"
EOF
chmod +x $C/usr/local/bin/tactios-minecraft
cat > $C/usr/share/applications/tactios-minecraft.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Minecraft (Java Edition)
GenericName=Minecraft Launcher
Comment=Play Minecraft Java Edition with Prism Launcher — tuned by TactiOS
Exec=/usr/local/bin/tactios-minecraft
Icon=org.prismlauncher.PrismLauncher
Categories=Game;
Keywords=minecraft;prism;java;
EOF

# Driver helper (NVIDIA etc.)
cat > $C/usr/local/bin/tactios-drivers <<'EOF'
#!/bin/bash
konsole --hide-menubar -e bash -c 'echo "TactiOS Driver Setup"; echo "Detected hardware & recommended drivers:"; echo; ubuntu-drivers devices 2>/dev/null; echo; read -p "Install recommended drivers now? [y/N] " a; if [ "$a" = y ] || [ "$a" = Y ]; then sudo ubuntu-drivers install && echo "Done — reboot to use the new drivers."; fi; read -p "Press Enter to close"'
EOF
chmod +x $C/usr/local/bin/tactios-drivers
cat > $C/usr/share/applications/tactios-drivers.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=TactiOS Driver Setup
Comment=Install recommended graphics drivers (NVIDIA etc.)
Exec=/usr/local/bin/tactios-drivers
Icon=preferences-system
Categories=System;Settings;
EOF

# Desktop icons for every new user
mkdir -p $C/etc/skel/Desktop
for f in tactios-minecraft steam tactios-drivers; do
  [ -f $C/usr/share/applications/$f.desktop ] && cp $C/usr/share/applications/$f.desktop $C/etc/skel/Desktop/ && chmod +x $C/etc/skel/Desktop/$f.desktop
done
# Installer icon (removed automatically on the installed system)
cat > $C/etc/skel/Desktop/install-tactios.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Install TactiOS
Comment=Install TactiOS to your hard drive
Exec=sudo -E calamares -d
Icon=tactios
Categories=System;
EOF
chmod +x $C/etc/skel/Desktop/install-tactios.desktop
cp $C/etc/skel/Desktop/install-tactios.desktop $C/usr/share/applications/install-tactios.desktop

# Prefer Breeze-Dark and Papirus in neofetch-style tools; welcome banner in terminal
cat > $C/etc/profile.d/tactios.sh <<'EOF'
alias fetch='neofetch'
EOF

# ---------- Calamares installer branding & flow ----------
CB=$C/etc/calamares
rm -rf $CB/branding/tactios; mkdir -p $CB/branding/tactios
cp $CB/branding/kubuntu/show.qml $CB/branding/tactios/ 2>/dev/null || true
cp $ART/logo-256.png $CB/branding/tactios/logo.png
cp $ART/logo-128.png $CB/branding/tactios/icon.png
convert $ART/wallpaper-1080.png -resize 800x450 $CB/branding/tactios/welcome.png
cp $ART/wallpaper-1080.png $CB/branding/tactios/slide1.png
cat > $CB/branding/tactios/show.qml <<'EOF'
import QtQuick 2.0;
import calamares.slideshow 1.0;
Presentation {
    id: presentation
    Timer { interval: 8000; running: true; repeat: true; onTriggered: presentation.goToNextSlide() }
    Slide {
        Image { anchors.fill: parent; source: "slide1.png"; fillMode: Image.PreserveAspectCrop }
        Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 30
               color: "#e8f3f5"; font.pixelSize: 22; text: "Installing TactiOS — built for play." }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#0b1520" }
        Text { anchors.centerIn: parent; color: "#2ee6c5"; font.pixelSize: 26; horizontalAlignment: Text.AlignHCenter
               text: "Minecraft Java Edition is one click away.\nOpen the Minecraft icon on your desktop after install." }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#0b1520" }
        Text { anchors.centerIn: parent; color: "#e8f3f5"; font.pixelSize: 24; horizontalAlignment: Text.AlignHCenter
               text: "Steam, GameMode, MangoHud and Vulkan are built in.\nNVIDIA user? Run “TactiOS Driver Setup” after install." }
    }
}
EOF
cat > $CB/branding/tactios/branding.desc <<'EOF'
---
componentName: tactios
welcomeStyleCalamares: false
welcomeExpandingLogo: true
windowExpanding: normal
windowSize: 1024px,640px
strings:
    productName:         TactiOS
    shortProductName:    TactiOS
    version:             1.0
    shortVersion:        1.0
    versionedName:       TactiOS 1.0
    shortVersionedName:  TactiOS 1.0
    bootloaderEntryName: TactiOS
    productUrl:          https://ubuntu.com/
    supportUrl:          https://help.ubuntu.com/
    knownIssuesUrl:      https://help.ubuntu.com/
    releaseNotesUrl:     https://help.ubuntu.com/
images:
    productLogo:         "logo.png"
    productIcon:         "icon.png"
    productWelcome:      "welcome.png"
slideshow:               "show.qml"
slideshowAPI:            1
style:
   SidebarBackground:    "#0b1520"
   SidebarText:          "#e8f3f5"
   SidebarTextCurrent:   "#2ee6c5"
   SidebarBackgroundCurrent: "#13303a"
EOF
S=$CB/settings.conf
sed -i 's/^branding: kubuntu/branding: tactios/' $S
# Drop Kubuntu's package-selection page and its actions (TactiOS ships one complete edition)
sed -i '/^  - pkgselect$/d; /contextualprocess@pkgselect_action/d; /contextualprocess@pkgselect_snap_action/d' $S
# Kernel, grub and shim are already in the image: no CD-ROM apt repo needed
cat > $CB/modules/before_bootloader_context.conf <<'EOF'
---
firmwareType:
    "*": "-/bin/true"
EOF
# Remove live-only packages on the installed system
cat > $CB/modules/packages.conf <<'EOF'
---
update_db: false
backend: apt
operations:
  - remove:
      - casper
      - calamares-settings-kubuntu
      - calamares-settings-ubuntu-common
      - calamares
EOF
sed -i 's/^distribution: Kubuntu/distribution: Ubuntu/' $CB/modules/automirror.conf
sed -i 's|internetCheckUrl:.*|internetCheckUrl:	http://archive.ubuntu.com|; s|^showDonateUrl:.*||' $CB/modules/welcome.conf
sed -i 's/showSupportUrl:.*/showSupportUrl:         false/; s/showKnownIssuesUrl:.*/showKnownIssuesUrl:     false/; s/showReleaseNotesUrl:.*/showReleaseNotesUrl:    false/' $CB/modules/welcome.conf
sed -i 's/requiredStorage:.*/requiredStorage:    20/; s/requiredRam:.*/requiredRam:        2.0/' $CB/modules/welcome.conf

# ---------- GRUB on the installed system ----------
cat > $C/etc/default/grub <<'EOF'
GRUB_DEFAULT=0
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=3
GRUB_DISTRIBUTOR="TactiOS"
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash preempt=full nowatchdog"
GRUB_CMDLINE_LINUX=""
GRUB_DISABLE_OS_PROBER=false
GRUB_BACKGROUND="/usr/share/tactios/grub-bg.png"
EOF
convert $ART/wallpaper-1080.png -resize 1920x1080 -brightness-contrast -25x0 $C/usr/share/tactios/grub-bg.png

# Plymouth boot splash: logo on dark
PT=$C/usr/share/plymouth/themes/spinner
if [ -d $PT ]; then cp $ART/logo-256.png $PT/watermark.png; fi

# Locales
sed -i 's/^# *en_US.UTF-8/en_US.UTF-8/; s/^# *el_GR.UTF-8/el_GR.UTF-8/' $C/etc/locale.gen 2>/dev/null || true
grep -q "^en_US.UTF-8" $C/etc/locale.gen || echo "en_US.UTF-8 UTF-8" >> $C/etc/locale.gen
grep -q "^el_GR.UTF-8" $C/etc/locale.gen || echo "el_GR.UTF-8 UTF-8" >> $C/etc/locale.gen
chroot $C locale-gen >/dev/null
echo 'LANG=en_US.UTF-8' > $C/etc/default/locale

# Services
chroot $C systemctl enable NetworkManager sddm zramswap >/dev/null 2>&1 || true
chroot $C systemctl set-default graphical.target >/dev/null 2>&1
# Netplan-less: let NetworkManager manage everything
mkdir -p $C/etc/NetworkManager/conf.d
printf '[keyfile]\nunmanaged-devices=none\n' > $C/etc/NetworkManager/conf.d/10-globally-managed-devices.conf

chroot $C update-desktop-database -q || true
chroot $C gtk-update-icon-cache -q -f /usr/share/icons/hicolor || true
echo "customize OK"
