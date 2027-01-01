# about: a missing ; in the options
# systems: debian12 ubuntu2404 leap156
# expect: bind.config
# also: commands.failed
f=/etc/bind/named.conf.options
[ -f $f ] || f=/etc/named.conf
sed -i 's/listen-on-v6 { any; };/listen-on-v6 { any; };\n\trecursion yes\n\tallow-query { any; };/' $f
systemctl restart named
