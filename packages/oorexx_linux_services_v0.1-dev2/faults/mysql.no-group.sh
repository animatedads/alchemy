# about: a line before the first [group]
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: mysql.config
f=/etc/my.cnf
[ -d /etc/mysql/conf.d ] && f=/etc/mysql/conf.d/extra.cnf
touch $f
cp $f /root/my.cnf.orig
( echo "max_connections = 500"; cat /root/my.cnf.orig ) > $f
