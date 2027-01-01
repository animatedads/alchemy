# about: a missing ; in the options
# systems: debian12 ubuntu2404 leap156 rocky9
# expect: bind.config
# also: commands.failed
f=/etc/bind/named.conf.options
[ -f $f ] || f=/etc/named.conf
sed -i '/^[[:space:]]*listen-on-v6/a\	minimal-responses yes\n\tquerylog yes;' $f
systemctl restart named
