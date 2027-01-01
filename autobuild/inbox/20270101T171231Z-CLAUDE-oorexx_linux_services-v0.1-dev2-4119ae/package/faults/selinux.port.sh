# about: Apache shall listen on 8081, which the policy gives to somebody else
# systems: rocky9
# expect: selinux.port
# also: commands.failed
echo "Listen 8081" > /etc/httpd/conf.d/shop.conf
systemctl restart httpd
