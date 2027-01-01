# about: a </Directory> is missing; Apache still runs with what it read before
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: apache.config
d=/etc/apache2/conf-enabled
[ -d $d ] || d=/etc/apache2/conf.d
[ -d $d ] || d=/etc/httpd/conf.d
cat > $d/private.conf <<'CONF'
<Directory /srv/private>
  Require ip 10.0.0.0/8
CONF
