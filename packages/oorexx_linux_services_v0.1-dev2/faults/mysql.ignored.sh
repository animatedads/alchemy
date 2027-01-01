# about: the file is writable for everybody, so the server leaves it out
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: mysql.file-ignored
# also: mysql.open-network
for f in /etc/mysql/mariadb.conf.d/50-server.cnf /etc/mysql/mysql.conf.d/mysqld.cnf /etc/my.cnf; do
  if [ -f $f ]; then chmod 777 $f; fi
done
