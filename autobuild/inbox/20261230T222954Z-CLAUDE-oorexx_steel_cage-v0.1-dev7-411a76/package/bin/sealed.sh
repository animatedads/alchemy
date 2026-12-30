#!/bin/sh
# sealed.sh PROGRAM ARGS - runs it where there is no network but a loopback of its own.  Architecture: Tom Dyer.  Claude (Opus 5.6)
# As root the program also loses root (user 65534). As another user it keeps its user, in a user namespace. Where the system allows neither, it does not run: exit 77.
# Python only because ooRexx has no call to raise the loopback or to give up root.
S='
import fcntl,socket,struct,os,sys
s=socket.socket();fcntl.ioctl(s,0x8914,struct.pack("16sH14x",b"lo",0x41));s.close()
if sys.argv[1]=="drop": os.setgroups([]);os.setgid(65534);os.setuid(65534)
os.execvp(sys.argv[2],sys.argv[2:])'
if [ "$(id -u)" = 0 ]; then W="unshare -n"; D=drop; else W="unshare -rn"; D=keep; fi
$W true 2>/dev/null || { echo "steel cage: this system does not let me seal a process" >&2; exit 77; }
exec env -i PATH="$PATH" HOME=/tmp LD_LIBRARY_PATH="$LD_LIBRARY_PATH" REXX_PATH="$REXX_PATH" ESTATE_PACKAGES="$ESTATE_PACKAGES" ALCHEMY_REPO_ROOT="$ALCHEMY_REPO_ROOT" SLAM_PKGDB="$SLAM_PKGDB" $W python3 -I -c "$S" $D "$@"
