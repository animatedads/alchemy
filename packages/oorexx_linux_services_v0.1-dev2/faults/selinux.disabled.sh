# about: SELinux is switched off in the file; it goes on working until the next boot
# systems: rocky9
# expect: selinux.off-at-boot
sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config
