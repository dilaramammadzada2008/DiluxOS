#!/bin/bash
# Dilux OS builder: Ubuntu baza + GNOME + kiber alətlər + Dilux AI (Claude + Ollama) + Calamares installer
set -euo pipefail
VER=1.3
W=/home/ubuntu/dilux
R=$W/chroot
ISO=$W/iso
F=$W/files
MODEL=${MODEL:-qwen2.5:1.5b}
CODENAME=$(lsb_release -cs)
MIRROR=http://archive.ubuntu.com/ubuntu
log(){ echo; echo "=== $* ==="; echo; }
mount_chroot(){ for d in dev dev/pts proc sys; do mountpoint -q $R/$d || mount --bind /$d $R/$d; done; }
umount_chroot(){ for d in sys proc dev/pts dev; do if mountpoint -q $R/$d; then umount -l $R/$d; fi; done; }
trap umount_chroot EXIT

log "1/7 Baza sistem: debootstrap $CODENAME"
mkdir -p $W
if [ ! -x $R/bin/bash ]; then debootstrap --arch=amd64 $CODENAME $R $MIRROR; fi
rm -f $R/etc/apt/sources.list.d/ubuntu.sources
cat > $R/etc/apt/sources.list << EOF2
deb $MIRROR $CODENAME main restricted universe multiverse
deb $MIRROR $CODENAME-updates main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu $CODENAME-security main restricted universe multiverse
EOF2
rm -f $R/etc/resolv.conf; cp -L /etc/resolv.conf $R/etc/resolv.conf
printf '#!/bin/sh\nexit 101\n' > $R/usr/sbin/policy-rc.d; chmod +x $R/usr/sbin/policy-rc.d
mount_chroot

log "2/7 Paketler: kernel, live, GNOME, kiber aletler, installer"
chroot $R /bin/bash -e << 'IN'
export DEBIAN_FRONTEND=noninteractive LC_ALL=C
apt-get update
apt-get -y upgrade
echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections
PKGS="linux-generic casper systemd-sysv sudo locales network-manager \
  gdm3 gnome-shell gnome-session gnome-shell-extensions gnome-control-center gnome-terminal nautilus \
  gnome-text-editor gnome-system-monitor gnome-disk-utility gnome-calculator gnome-tweaks baobab eog evince \
  file-roller gnome-keyring xdg-user-dirs-gtk dconf-cli xorg fonts-cantarell fonts-dejavu fonts-noto-core \
  python3 python3-tk curl wget ca-certificates nano vim less htop git jq pciutils usbutils rsync \
  grub-pc-bin grub-efi-amd64-bin grub2-common efibootmgr os-prober dosfstools mtools"
apt-get install -y $PKGS snapd- ubuntu-session- gnome-initial-setup- || apt-get install -y $PKGS snapd-
TOOLS="nmap ncat masscan amass sublist3r dnsrecon dnsenum whatweb wafw00f whois bind9-dnsutils traceroute mtr-tiny \
  sqlmap nikto gobuster ffuf wfuzz dirb sslscan testssl.sh hydra medusa john hashcat hashid cewl crunch \
  wireshark tshark tcpdump netcat-openbsd socat proxychains4 tor aircrack-ng reaver macchanger \
  binwalk foremost libimage-exiftool-perl steghide radare2 gdb strace ltrace yara lynis rkhunter chkrootkit \
  ufw gufw python3-pip python3-scapy python3-impacket smbclient ldap-utils snmp net-tools openvpn wireguard-tools"
AV=""
for p in $TOOLS; do if apt-cache show "$p" > /dev/null 2>&1; then AV="$AV $p"; else echo "SKIP_TOOL $p"; fi; done
apt-get install -y --no-install-recommends $AV || for p in $AV; do apt-get install -y --no-install-recommends $p || echo "FAIL_TOOL $p"; done
apt-get install -y --no-install-recommends calamares
install -d -m 0755 /etc/apt/keyrings
if curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc; then
  echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list
  printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' > /etc/apt/preferences.d/mozilla
  apt-get update
  apt-get install -y firefox || echo "FIREFOX_SKIPPED"
fi
EXTRA="systemd-resolved netplan.io plymouth plymouth-label plymouth-themes virtualbox-guest-utils virtualbox-guest-x11 docker.io wl-clipboard"
AV2=""
for p in $EXTRA; do if apt-cache show "$p" > /dev/null 2>&1; then AV2="$AV2 $p"; else echo "SKIP_EXTRA $p"; fi; done
apt-get install -y $AV2 || for p in $AV2; do apt-get install -y $p || echo "FAIL_EXTRA $p"; done
locale-gen en_US.UTF-8 az_AZ.UTF-8 || true
update-locale LANG=en_US.UTF-8
apt-get clean
IN
rm -f $R/etc/resolv.conf; cp -L /etc/resolv.conf $R/etc/resolv.conf

log "3/7 Ollama ve lokal model: $MODEL"
if ! command -v ollama > /dev/null; then curl -fsSL https://ollama.com/install.sh | sh; fi
systemctl start ollama || true
for i in $(seq 1 30); do curl -s http://127.0.0.1:11434 > /dev/null && break; sleep 1; done
ollama pull "$MODEL"
install -D -m755 "$(command -v ollama)" $R/usr/local/bin/ollama
if [ -d /usr/local/lib/ollama ]; then
  mkdir -p $R/usr/local/lib/ollama
  rsync -a --delete --exclude 'cuda_*' --exclude 'rocm*' --exclude 'vulkan*' /usr/local/lib/ollama/ $R/usr/local/lib/ollama/
fi
mkdir -p $R/usr/share/ollama/models
rsync -a --delete /usr/share/ollama/.ollama/models/ $R/usr/share/ollama/models/
cat > $R/etc/systemd/system/ollama.service << 'EOF2'
[Unit]
Description=Ollama - Dilux lokal AI
After=network.target

[Service]
ExecStart=/usr/local/bin/ollama serve
Environment=OLLAMA_MODELS=/usr/share/ollama/models
Environment=HOME=/root
Restart=always

[Install]
WantedBy=multi-user.target
EOF2
chroot $R systemctl enable ollama.service

log "4/7 Brendinq sekilleri"
DEBIAN_FRONTEND=noninteractive apt-get install -y python3-pil fonts-dejavu-core > /dev/null
rm -rf $F/isoextra
python3 $F/gen_branding.py $F/overlay $F/isoextra

log "5/7 Dilux fayllari, tema, installer ayarlari"
rsync -a --chown=root:root $F/overlay/ $R/
chmod 755 $R/usr/local/bin/dilux-* $R/usr/local/sbin/dilux-*
rm -f $R/etc/os-release
cat > $R/etc/os-release << EOF2
PRETTY_NAME="Dilux OS $VER"
NAME="Dilux OS"
VERSION_ID="$VER"
VERSION="$VER"
ID=dilux
ID_LIKE="ubuntu debian"
EOF2
printf 'DISTRIB_ID=Dilux\nDISTRIB_RELEASE=%s\nDISTRIB_DESCRIPTION="Dilux OS %s"\n' $VER $VER > $R/etc/lsb-release
printf 'Dilux OS %s \\n \\l\n\n' $VER > $R/etc/issue
echo dilux > $R/etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 dilux\n' > $R/etc/hosts
cat > $R/etc/casper.conf << 'EOF2'
export USERNAME="dilux"
export USERFULLNAME="Dilux User"
export HOST="dilux"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="Dilux"
EOF2

chroot $R /bin/bash -e << 'IN'
for t in nmap masscan sqlmap nikto gobuster ffuf wfuzz hydra john hashcat aircrack-ng binwalk radare2 amass sublist3r dnsrecon whatweb tcpdump lynis; do
  command -v $t > /dev/null || continue
  cat > /usr/share/applications/dilux-tool-$t.desktop << EOT
[Desktop Entry]
Name=$t
Comment=Kiber alet: $t
Exec=gnome-terminal --title=$t -- bash -c "$t --help 2>&1 | head -n 40; echo; exec bash"
Icon=utilities-terminal
Terminal=false
Type=Application
Categories=X-Dilux-Cyber;
EOT
done
rm -f /etc/xdg/autostart/dilux-firstrun.desktop /usr/local/bin/dilux-firstrun /etc/skel/.config/autostart/dilux-ai.desktop
chmod 600 /etc/netplan/01-network-manager-all.yaml
systemctl enable dilux-vmfix.service
systemctl enable dilux-live-focus.service
systemctl mask casper-md5check.service || true
systemctl disable docker.service docker.socket 2> /dev/null || true
if [ -f /usr/share/plymouth/themes/dilux/dilux.plymouth ]; then
  update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/dilux/dilux.plymouth 300 || true
  update-alternatives --set default.plymouth /usr/share/plymouth/themes/dilux/dilux.plymouth || true
  command -v plymouth-set-default-theme > /dev/null && plymouth-set-default-theme dilux || true
fi
grep -q '/etc/dilux/bashrc' /etc/bash.bashrc || printf '\n[ -f /etc/dilux/bashrc ] && . /etc/dilux/bashrc\n' >> /etc/bash.bashrc
dconf update
IN

log "6/7 initramfs ve temizlik"
chroot $R /bin/bash -e << 'IN'
update-initramfs -u -k all
truncate -s 0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
apt-get clean
rm -rf /tmp/*
IN
rm -f $R/usr/sbin/policy-rc.d
ln -sf ../run/systemd/resolve/stub-resolv.conf $R/etc/resolv.conf
umount_chroot

log "7/7 ISO yigilir"
rm -f $W/dilux-*.iso
rm -rf $ISO; mkdir -p $ISO/casper $ISO/boot/grub/fonts
cp "$(ls $R/boot/vmlinuz-* | sort -V | tail -1)" $ISO/casper/vmlinuz
cp "$(ls $R/boot/initrd.img-* | sort -V | tail -1)" $ISO/casper/initrd
cp $F/isoextra/boot/grub/dilux-bg.png $ISO/boot/grub/
[ -f /usr/share/grub/unicode.pf2 ] && cp /usr/share/grub/unicode.pf2 $ISO/boot/grub/fonts/
mksquashfs $R $ISO/casper/filesystem.squashfs -noappend -comp xz
du -sx --block-size=1 $R | cut -f1 > $ISO/casper/filesystem.size
cat > $ISO/boot/grub/grub.cfg << EOF2
set timeout=8
set default=0
set gfxpayload=keep
insmod all_video
insmod gfxterm
insmod png
if loadfont /boot/grub/fonts/unicode.pf2; then
  set gfxmode=auto
  terminal_output gfxterm
  background_image /boot/grub/dilux-bg.png
  set color_normal=light-gray/black
  set color_highlight=white/black
  set menu_color_normal=light-gray/black
  set menu_color_highlight=light-cyan/black
fi
menuentry "Dilux OS $VER - Live" {
  linux /casper/vmlinuz boot=casper quiet splash ---
  initrd /casper/initrd
}
menuentry "Dilux OS $VER - Live (safe graphics)" {
  linux /casper/vmlinuz boot=casper nomodeset ---
  initrd /casper/initrd
}
menuentry "Dilux OS $VER - Live (RAM-a yukle)" {
  linux /casper/vmlinuz boot=casper toram quiet splash ---
  initrd /casper/initrd
}
EOF2
grub-mkrescue -o $W/dilux-$VER.iso $ISO -- -volid DILUX
ls -lh $W/dilux-$VER.iso
log "HAZIRDIR: $W/dilux-$VER.iso"
