# about: Apache passes pages on to a program on port 3000, which the policy forbids as shipped
# systems: rocky9
# expect: selinux.proxy
echo "ProxyPass /app http://127.0.0.1:3000/" > /etc/httpd/conf.d/app.conf
systemctl restart httpd
