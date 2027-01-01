# about: the pages are put into /data/web: the rights are right and the label is not
# systems: rocky9
# expect: selinux.content
mkdir -p /data/web
echo "<h1>Shop</h1>" > /data/web/index.html
chmod -R 755 /data/web
cat > /etc/httpd/conf.d/shop.conf <<'CONF'
DocumentRoot /data/web
<Directory /data/web>
  Require all granted
</Directory>
CONF
systemctl restart httpd
