# about: ldap_uris instead of ldap_uri: sssd starts and has no server
# systems: rocky9
# expect: ldap.sssd-option
# also: ldap.unreachable
sed -i 's/^ldap_uri /ldap_uris /' /etc/sssd/sssd.conf
systemctl restart sssd
