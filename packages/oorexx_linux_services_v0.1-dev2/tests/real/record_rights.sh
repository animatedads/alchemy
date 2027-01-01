#!/bin/bash
# record_rights.sh -- what the programs of a real Ubuntu 24.04 say to somebody who is not root; writes rights.txt.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. Root in a throw-away container; works in /srv/rr only.
cd "$(dirname "$0")" || exit 1; out=$PWD/rights.txt; ver=$(dpkg-query -W -f '${Package} ${Version} ' coreutils grep sed)
setup() { rm -rf /srv/rr; mkdir -p /srv/rr/d /srv/rr/o; cd /srv/rr || exit 1; echo aa > d/a; echo ss > d/s; echo bb > o/b; echo cc > o/c; echo ee > d/e; chmod 600 d/s; chmod 755 d o; chmod 666 d/e; chown -R nobody:nogroup o; chown root:root o/c; }
echo "# what the programs of Ubuntu 24.04 ($ver) say to who is not root; written by record_rights.sh. Do not edit." > "$out"
while IFS= read -r c; do setup; r=$(setpriv --reuid nobody --regid nogroup --clear-groups env -i PATH=/usr/bin:/bin LC_ALL=C bash -c "$c" 2>&1 < /dev/null); s=$?; printf '%s\n=%d %s\n' "$c" $s "$(printf '%s' "$r" | tr '\n' '|')" >> "$out"; done <<'L'
cp d/a o/x; cat o/x
cp o/b d/x
cp o/b d/a
cp d/s o/x
cp o/b d/e; cat d/e
cp o/b o/c; cat o/c
mv o/b d/x
mv d/a o/x
mv o/c o/x; cat o/x
rm d/a
rm -f d/a
rm -f o/c; ls o
rm -rf d
mkdir d/x
mkdir -p d/x/y
mkdir o/x; ls o
touch d/x
touch d/a
touch o/x; ls o
ln -s /etc/passwd d/x
ln -s /etc/passwd o/x; ls o
chmod 777 d/a
chmod 600 o/b; ls o
chmod 600 o/c
chown nobody d/a
chgrp root o/b
cat d/s
cat d/a d/s
grep s d/s
head -1 d/s
tail -1 d/s
sed s/a/b/ d/s
wc -l d/s
echo x > d/a
echo x > d/x
echo x >> d/e; cat d/e
echo x >> o/c
sed -i s/a/b/ d/a
L
rm -rf /srv/rr
