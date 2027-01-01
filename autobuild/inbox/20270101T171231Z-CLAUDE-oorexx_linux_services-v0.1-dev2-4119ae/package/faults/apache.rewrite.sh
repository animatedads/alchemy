# about: a site uses RewriteEngine and mod_rewrite is not switched on
# systems: debian12 ubuntu2404 leap156
# expect: apache.config
# also: commands.failed
d=/etc/apache2/sites-enabled
[ -d $d ] || d=/etc/apache2/vhosts.d
cat > $d/shop.conf <<'CONF'
<VirtualHost *:80>
  ServerName shop.example.com
  RewriteEngine On
  RewriteRule ^/old$ /new [R=301]
</VirtualHost>
CONF
systemctl restart apache2
