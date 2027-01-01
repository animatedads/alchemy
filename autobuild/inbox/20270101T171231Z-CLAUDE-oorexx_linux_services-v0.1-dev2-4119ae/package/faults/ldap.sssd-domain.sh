# about: the domain is renamed in one of the two places
# systems: rocky9
# expect: ldap.sssd-domain
# also: commands.failed
sed -i 's/^domains = .*/domains = corp.local/' /etc/sssd/sssd.conf
systemctl restart sssd
