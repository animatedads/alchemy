# about: the SELinux part of a Red Hat guide
# systems: debian12 ubuntu2404 leap156
# expect: apparmor.selinux-file
# also: commands.foreign
setenforce 1
mkdir -p /etc/selinux
echo "SELINUX=enforcing" > /etc/selinux/config
restorecon -R /etc
