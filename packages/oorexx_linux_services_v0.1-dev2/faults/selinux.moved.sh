# about: a file is written in /root and moved into place: it keeps the label of /root
# systems: rocky9
# expect: selinux.label
# also: commands.failed
echo "ServerTokens Prod" > /root/hardening.conf
mv /root/hardening.conf /etc/httpd/conf.d/hardening.conf
systemctl restart httpd
