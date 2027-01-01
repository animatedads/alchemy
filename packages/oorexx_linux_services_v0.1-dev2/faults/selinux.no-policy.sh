# about: a policy is named that is not on the machine: it does not boot
# systems: rocky9
# expect: selinux.no-policy
sed -i 's/^SELINUXTYPE=.*/SELINUXTYPE=strict/' /etc/selinux/config
