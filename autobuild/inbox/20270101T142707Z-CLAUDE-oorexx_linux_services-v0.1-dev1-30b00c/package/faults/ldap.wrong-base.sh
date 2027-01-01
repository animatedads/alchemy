# about: the base of an example was copied with the rest
# systems: debian12 leap156
# expect: ldap.unreachable
sed -i 's/^base .*/base dc=my-domain,dc=com/' /etc/nslcd.conf
systemctl restart nslcd
