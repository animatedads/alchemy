# about: a setting of the old /etc/ldap.conf in nslcd.conf: nslcd does not know it
# systems: debian12 ubuntu2404 leap156
# expect: ldap.unknown-keyword
# also: ldap.unreachable commands.failed
echo "pam_password md5" >> /etc/nslcd.conf
systemctl restart nslcd
