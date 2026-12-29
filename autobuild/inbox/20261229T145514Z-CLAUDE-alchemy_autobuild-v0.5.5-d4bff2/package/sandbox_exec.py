#!/usr/bin/env python3
"""Alchemy Autobuild v0.5.5: start one test command in rooms of its own.

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.

    python3 sandbox_exec.py --tmp DIR [--keep PATH]... [--host-network] -- argv...

The command gets, for itself and for everything it starts:
    /tmp        DIR, a folder on disk that belongs to one build slot
    /dev/shm    an empty one
    IPC         its own System V and POSIX message queues, semaphores, shared memory
    network     its own, with only loopback (127.0.0.1), unless --host-network

So three builds can each listen on port 7331, or each write /tmp/test.db, and
not meet. The rest of the machine is as it was: same user, same files, same
home. This is separation between builds, not a security boundary.

How: Linux namespaces, as bubblewrap uses them, with nothing to install. The
user is mapped to itself, so the command runs as the same user with no
privilege. --keep names folders that must stay where they are if they lie
under /tmp (the acceptance tests keep their Autobuild root there).

--probe tries all of it with /bin/true and says OK or why not. Exit 125 and a
line starting AUTOBUILD_SANDBOX: mean the rooms could not be built; the
command was not run.
"""
import ctypes
import ctypes.util
import fcntl
import os
import socket
import struct
import sys

CLONE_NEWNS, CLONE_NEWIPC, CLONE_NEWUSER, CLONE_NEWNET = 0x00020000, 0x08000000, 0x10000000, 0x40000000
MS_BIND, MS_REC, MS_PRIVATE = 4096, 16384, 1 << 18
SIOCGIFFLAGS, SIOCSIFFLAGS, IFF_UP = 0x8913, 0x8914, 1

_libc = ctypes.CDLL(ctypes.util.find_library("c") or "libc.so.6", use_errno=True)


def mount(source, target, fstype, flags):
    r = _libc.mount(source.encode() if source else None, target.encode(),
                    fstype.encode() if fstype else None, ctypes.c_ulong(flags), None)
    if r != 0:
        e = ctypes.get_errno()
        raise OSError(e, f"mount {source} on {target}: {os.strerror(e)}")


def loopback_up():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        name = struct.pack("16sH14s", b"lo", 0, b"")
        flags = struct.unpack("16sH14s", fcntl.ioctl(s, SIOCGIFFLAGS, name))[1]
        fcntl.ioctl(s, SIOCSIFFLAGS, struct.pack("16sH14s", b"lo", flags | IFF_UP, b""))
    finally:
        s.close()


def build(tmp, keep, host_network):
    uid, gid, cwd = os.getuid(), os.getgid(), os.getcwd()
    tmp = os.path.realpath(tmp)
    os.makedirs(tmp, exist_ok=True)
    os.unshare(CLONE_NEWUSER | CLONE_NEWNS | CLONE_NEWIPC | (0 if host_network else CLONE_NEWNET))
    with open("/proc/self/setgroups", "w") as f:
        f.write("deny")
    with open("/proc/self/uid_map", "w") as f:
        f.write(f"{uid} {uid} 1")
    with open("/proc/self/gid_map", "w") as f:
        f.write(f"{gid} {gid} 1")
    mount(None, "/", None, MS_REC | MS_PRIVATE)            # what is mounted here is not seen outside
    old_tmp = os.path.realpath("/tmp")
    stay = [os.path.realpath(k) for k in keep] + (["/tmp/.X11-unix"] if os.path.isdir("/tmp/.X11-unix") else [])
    for path in stay:
        if not os.path.isdir(path) or not path.startswith(old_tmp + "/"):
            continue
        inside = os.path.join(tmp, os.path.relpath(path, old_tmp))
        os.makedirs(inside, exist_ok=True)
        mount(path, inside, None, MS_BIND)
    mount(tmp, "/tmp", None, MS_BIND | MS_REC)
    if os.path.isdir("/dev/shm"):
        mount("tmpfs", "/dev/shm", "tmpfs", 0)
    if not host_network:
        loopback_up()
    os.chdir(cwd)


def main(argv):
    tmp, keep, host_network, probe = None, [], False, False
    i = 0
    while i < len(argv) and argv[i] != "--":
        a = argv[i]
        if a == "--tmp":
            i += 1
            tmp = argv[i]
        elif a == "--keep":
            i += 1
            keep.append(argv[i])
        elif a == "--host-network":
            host_network = True
        elif a == "--probe":
            probe = True
        else:
            print("AUTOBUILD_SANDBOX: unknown argument " + a, file=sys.stderr)
            return 125
        i += 1
    command = ["/bin/true"] if probe else argv[i + 1:]
    if probe:
        os.chdir("/")
    if tmp is None or not command:
        print("AUTOBUILD_SANDBOX: --tmp DIR and a command are required", file=sys.stderr)
        return 125
    try:
        build(tmp, keep, host_network)
    except Exception as e:
        print(f"AUTOBUILD_SANDBOX: {type(e).__name__}: {e}", file=sys.stderr)
        return 125
    if probe:
        print("OK")
        return 0
    try:
        os.execvp(command[0], command)
    except OSError as e:
        # what a shell says for the same mistakes, so a test's verdict reads the same with and without
        print(f"{command[0]}: {e.strerror}", file=sys.stderr)
        return 127 if e.errno == 2 else 126


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
