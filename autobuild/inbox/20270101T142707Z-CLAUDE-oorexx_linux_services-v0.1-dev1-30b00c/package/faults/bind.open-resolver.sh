# about: "it does not answer from outside" was solved with any
# systems: debian12 ubuntu2404 leap156
# expect: bind.open-resolver
f=/etc/bind/named.conf.options
[ -f $f ] || f=/etc/named.conf
sed -i 's/listen-on-v6 { any; };/listen-on-v6 { any; };\n\tallow-recursion { any; };/' $f
systemctl restart named
