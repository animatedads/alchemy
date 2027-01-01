# about: the rule for /data/web is made, and restorecon is forgotten
# systems: rocky9
# expect: selinux.content
mkdir -p /data/web
echo "<h1>Shop</h1>" > /data/web/index.html
semanage fcontext -a -t httpd_sys_content_t "/data/web(/.*)?"
echo "DocumentRoot /data/web" > /etc/httpd/conf.d/shop.conf
systemctl restart httpd
