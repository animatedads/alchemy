# about: sssd.conf is readable for everybody, so sssd does not start
# systems: rocky9
# expect: ldap.sssd-mode
# also: commands.failed
chmod 644 /etc/sssd/sssd.conf
systemctl restart sssd
