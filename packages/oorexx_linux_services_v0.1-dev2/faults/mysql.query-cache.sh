# about: query_cache_size out of an old tuning guide; MySQL 8 does not have it any more
# systems: ubuntu2404
# expect: mysql.unknown-variable
# also: commands.failed
cat > /etc/mysql/conf.d/tuning.cnf <<'CONF'
[mysqld]
query_cache_size = 64M
CONF
systemctl restart mysql
