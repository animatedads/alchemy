# about: passwd is asked from sss only; no sssd is installed
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: pam.name-unknown
# also: sudo.pam pam.slow-names pam.changed-by-hand pam.remote-first ldap.not-asked
sed -i 's/^passwd:.*/passwd: sss/' /etc/nsswitch.conf
