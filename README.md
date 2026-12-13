# Dilux OS

**AI inteqrasiya olunmuş Linux əməliyyat sistemi.** Ubuntu bazası üzərində qurulub: GNOME masaüstü, kiber təhlükəsizlik alətləri və daxili Dilux AI köməkçisi var.

## Xüsusiyyətlər

- **Dilux AI**: ayrıca tətbiq kimi açılan AI köməkçi. İnternet olanda Claude (API açarı ilə), olmayanda lokal model (Ollama + `qwen2.5:1.5b`) işləyir. Sistem əmrlərini təklif edir və yalnız icazə verəndən sonra icra edir. Təhlükəli əmrlər xüsusi xəbərdarlıqla göstərilir.
- **Terminalda `??`**
  - `?? diskim nə qədər doludur`: AI cavab verir, lazım olsa əmr təklif edir
  - `??` (xətadan sonra): son əmrin niyə xəta verdiyini izah edir
- **Kiber alətlər**: nmap, sqlmap, nikto, gobuster, ffuf, hydra, john, hashcat, Wireshark, aircrack-ng, radare2 və s. ("Kiber Alətlər" qovluğu, `dilux-cyber` əmri)
- **CTF Laboratoriyası** (`dilux-lab start`): OWASP Juice Shop və DVWA, yalnız `localhost`-da işləyir
- **Açılış animasiyası**: Plymouth mövzusu (fırlanan halqa və "D")
- **Calamares quraşdırıcısı**: sistemi diskə qurmaq üçün
- **VirtualBox/VMware uyğunluğu**: qara ekran düzəlişi, NetworkManager, guest utils

> Kiber alətlərdən yalnız öz sistemlərində, CTF/laboratoriya mühitlərində və icazəli (in-scope) hədəflərdə istifadə et.

## Yükləmə

Hazır ISO: [Releases → Dilux OS 1.3](https://github.com/dilaramammadzada2008/DiluxOS/releases/tag/v1.3)

ISO iki hissəyə bölünüb (`dilux-1.3.iso.part0` və `dilux-1.3.iso.part1`). Hər ikisini yüklə və birləşdir:

- **Windows:** `copy /b dilux-1.3.iso.part0 + dilux-1.3.iso.part1 dilux-1.3.iso`
- **Linux/macOS:** `cat dilux-1.3.iso.part0 dilux-1.3.iso.part1 > dilux-1.3.iso`

## Quruluş

```
build.sh                      ISO-nu yığan əsas skript (7 addım)
files/gen_branding.py         loqo, divar kağızı, GRUB və Plymouth şəkillərini yaradır
files/overlay/                sistemə kopyalanan fayllar
  usr/local/bin/dilux-ai        AI köməkçi (Python/Tk + CLI)
  usr/local/bin/dilux-cyber     kiber alətlərin siyahısı
  usr/local/bin/dilux-lab       CTF laboratoriyası
  usr/local/sbin/dilux-vmfix    VirtualBox/VMware ekran düzəlişi
  usr/local/sbin/dilux-live-focus  live rejimdə masaüstünü önə gətirir
  etc/dilux/bashrc              `??` əmri
  etc/calamares/                quraşdırıcı ayarları
  usr/share/plymouth/themes/dilux/  açılış animasiyası
tools/                        QEMU ilə test skriptləri
```

## ISO-nu yığmaq

Ubuntu 26.04 (amd64) maşınında, ən azı 40 GB boş disk ilə:

```bash
sudo apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin mtools rsync python3-pil
mkdir -p /home/ubuntu/dilux
cp -r build.sh files /home/ubuntu/dilux/
sudo bash /home/ubuntu/dilux/build.sh 2>&1 | tee build.log
```

Nəticə: `/home/ubuntu/dilux/dilux-1.3.iso` (~3.3 GB). Yığım təxminən 45–60 dəqiqə çəkir.

## VirtualBox-da işlətmək

- Type: Linux, Ubuntu (64-bit), RAM 4 GB+, 2 CPU
- **System → Enable EFI** aktiv olsun
- Display: VMSVGA, 128 MB video yaddaş

## Versiyalar

- **1.3**: Plymouth animasiyası, `??` terminal əmri, CTF lab, şəbəkə/DNS/VM düzəlişləri, yeni alt yazı
- **1.2**: GNOME masaüstü, kiber alətlər, ayrıca AI tətbiqi
- **1.1**: brendinq, Calamares installer, AI əmr icrası
- **1.0**: ilk live ISO
