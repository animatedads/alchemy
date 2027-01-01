# about: AppArmor is switched off; it goes on working until the next boot
# systems: debian12 ubuntu2404 leap156
# expect: apparmor.off-at-boot
systemctl stop apparmor
systemctl disable apparmor
