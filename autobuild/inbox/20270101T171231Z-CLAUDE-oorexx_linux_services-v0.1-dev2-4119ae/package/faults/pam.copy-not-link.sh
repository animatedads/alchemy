# about: common-auth is copied to be changed; what pam-config does has no effect any more
# systems: leap156
# expect: pam.changed-by-hand
# also: commands.failed
cp /etc/pam.d/common-auth /root/common-auth
rm /etc/pam.d/common-auth
cp /root/common-auth /etc/pam.d/common-auth
pam-config --delete --ldap
