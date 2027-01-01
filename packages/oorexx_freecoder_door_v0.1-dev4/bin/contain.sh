#!/usr/bin/env bash
# contain.sh -- runs one command for the free-coder door inside new user, network, mount and
# process namespaces: no network but its own loopback, every file system read-only except the
# job folder, /tmp private and empty.  Called only by FcDoor (src/FcDoor.cls).
#   contain.sh probe JOB            prints  network=closed|open  files=readonly|writable
#                                           memory=limited|unlimited  time=limited|unlimited
#   contain.sh run   JOB COMMAND...  runs COMMAND with JOB as working folder
# Why bash: unshare(1) and mount(8) are the tools, and the part inside the namespaces has to be a
# separate process.  Everything else is ooRexx.
# Exit 97: the namespaces could not be made.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), free-coder chat, 1 Jan 2027.
set -u
mode="$1"; job="$2"; shift 2
me="$(cd "$(dirname "$0")" && pwd)/contain.sh"
if [[ "$mode" == probe || "$mode" == run ]]; then
  unshare -r -n -m -p -f --kill-child true 2>/dev/null || exit 97
  exec unshare -r -n -m -p -f --kill-child bash "$me" "in-$mode" "$job" "$@"
fi
mount --make-rprivate / 2>/dev/null
mount --bind "$job" "$job" || exit 97
# every other mount read-only; the job folder stays as it is
while read -r _ _ _ _ at _; do
  at="$(printf '%b' "$at")"
  [[ "$at" == "$job" ]] && continue
  case "$at" in /proc|/proc/*|/sys|/sys/*|/dev|/dev/*) continue;; esac
  mount -o remount,bind,ro "$at" 2>/dev/null
done < /proc/self/mountinfo
# folders of the caller that hold private things are covered by an empty one
for d in .ssh .gnupg .aws .config .ollama Downloads Documents; do
  d="${DOOR_HOME:-/root}/$d"
  [[ -d "$d" && "$job/" != "$d/"* ]] && mount -t tmpfs -o size=1m,ro tmpfs "$d" 2>/dev/null
done
[[ "$job/" != /tmp/* ]] && mount -t tmpfs -o size=64m tmpfs /tmp 2>/dev/null
mount -t proc proc /proc 2>/dev/null
ip link set lo up 2>/dev/null || python3 -I -c '
import fcntl, socket, struct
s = socket.socket(); r = struct.pack("16sh14x", b"lo", 0x1 | 0x40)
fcntl.ioctl(s, 0x8914, r)' 2>/dev/null
cd "$job" || exit 97
if [[ "$mode" == in-probe ]]; then
  others="$(tail -n +3 /proc/net/dev | grep -vc '^ *lo:')"
  [[ "$others" == 0 ]] && echo network=closed || echo network=open
  files=readonly
  for d in "$(dirname "$job")" "$(dirname "$me")" "${DOOR_HOME:-/root}" /var/tmp; do
    [[ -d "$d" ]] || continue
    if ( : > "$d/.fc_door_probe.$$" ) 2>/dev/null; then files=writable; rm -f "$d/.fc_door_probe.$$"; fi
  done
  echo "files=$files"
  # the limits of the caller (prlimit) must hold in here: ask for more than they allow
  if python3 -I -c 'import mmap; mmap.mmap(-1, 6 << 30)' 2>/dev/null; then echo memory=unlimited; else echo memory=limited; fi
  timeout -k 1 0.3 sleep 3; [[ $? == 124 ]] && echo time=limited || echo time=unlimited
  exit 0
fi
exec "$@"
