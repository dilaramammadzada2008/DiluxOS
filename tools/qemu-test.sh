#!/bin/bash
# Dilux 1.3 QEMU testi: qrafik + serial konsol
cd ~/dilux && rm -rf qt && mkdir qt && cd qt
xorriso -osirrox on -indev ../dilux-1.3.iso -extract /casper/vmlinuz vmlinuz -extract /casper/initrd initrd > /dev/null 2>&1
ls -l vmlinuz initrd
KVM=""; [ -e /dev/kvm ] && KVM="-enable-kvm -cpu host"
tmux kill-session -t q 2> /dev/null
tmux new -d -s q -x 200 -y 50 "qemu-system-x86_64 -m 4096 -smp 2 $KVM -cdrom ../dilux-1.3.iso -kernel vmlinuz -initrd initrd -append 'boot=casper quiet splash console=tty0 console=ttyS0' -vga std -display none -monitor unix:/tmp/qm.sock,server,nowait -serial stdio -nic user,model=e1000"
echo QEMU_STARTED
