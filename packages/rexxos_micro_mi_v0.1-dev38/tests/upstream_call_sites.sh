#!/bin/sh
# Read-only inventory, not a native upstream compile.
set -eu
[ "$#" -eq 1 ] || { echo 'usage: upstream_call_sites.sh /path/to/pinned/upstream' >&2; exit 2; }
root=$1
sh "$(dirname "$0")/source_inventory.sh" "$root"
for expr in 'SysThread::createThread' 'SysSemaphore::createTimeOut' 'pthread_t' 'thread_id_t' 'thread_local' 'SysActivity::' 'getMillisecondTicks'; do
    echo "=== $expr ==="
    rc=0
    git -C "$root" grep -n -F "$expr" -- common interpreter rexxapi api || rc=$?
    [ "$rc" -le 1 ] || exit "$rc"
done
