# about: a zone with a CNAME beside other records, which no name server loads
# systems: debian12 ubuntu2404 rocky9
# expect: bind.zone
# also: bind.open-transfer
c=/etc/bind/named.conf.local; z=/etc/bind
[ -f $c ] || { c=/etc/named.conf; z=/var/named; }
cat >> $c <<CONF
zone "example.com" {
	type master;
	file "$z/db.example.com";
};
CONF
cat > $z/db.example.com <<'CONF'
$TTL 3600
@	IN SOA ns1.example.com. admin.example.com. ( 2027010101 3600 900 604800 300 )
	IN NS ns1.example.com.
	IN A 192.0.2.10
ns1	IN A 192.0.2.53
www	IN CNAME example.com.
www	IN TXT "v=spf1 -all"
CONF
systemctl reload named
