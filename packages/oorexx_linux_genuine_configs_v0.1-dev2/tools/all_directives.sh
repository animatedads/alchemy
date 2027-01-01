#!/bin/sh
# all_directives.sh PROGRAM MODULE-FOLDER -- every directive that an Apache knows, with the module it belongs to: loads all modules and
# asks the program itself (-L). Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027. Writes in a new folder of /tmp only.
T=$(mktemp -d); first="proxy watchdog dav session socache_shmcb slotmem_shm cache ldap dbd"
for mpm in event worker prefork; do
  [ -f "$2/mod_mpm_$mpm.so" ] || continue
  { echo "ServerRoot \"$T\""; echo "ErrorLog $T/error"; echo "LoadModule mpm_${mpm}_module $2/mod_mpm_$mpm.so"
  for n in $first; do [ -f "$2/mod_$n.so" ] && echo "LoadModule ${n}_module $2/mod_$n.so"; done
  for m in "$2"/mod_*.so; do n=${m##*/mod_}; n=${n%.so}; case " $first mpm_event mpm_prefork mpm_worker cgi lbmethod_heartbeat " in *" $n "*) ;; *) echo "LoadModule ${n}_module $m";; esac; done; } > "$T/all.conf"
  APACHE_RUN_DIR=$T "$1" -f "$T/all.conf" -L 2>/dev/null | grep '^[<A-Za-z].*([a-zA-Z_0-9]*\.c)$'
done | LC_ALL=C sort -u
rm -rf -- "$T"
