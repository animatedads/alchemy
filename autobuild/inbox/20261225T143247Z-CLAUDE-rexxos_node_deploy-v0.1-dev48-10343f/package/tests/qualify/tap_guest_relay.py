#!/usr/bin/env python3
"""tap_guest_relay.py TAP VETH -- stands in for QEMU's TAP backend in the L2 test.

QEMU attaches a guest NIC to a TAP by reading and writing the TAP's file descriptor.  This does the
same: frames the bridge sends out of TAP arrive on the fd and are written to VETH (whose other end is
the "guest" eth0 in its namespace); frames from VETH are written to the fd.  It counts each way, so a
test can see whether the bridge delivered anything to the TAP (the ED209F candidate2 failure).
Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.
"""
import fcntl, os, select, signal, socket, struct, sys
TUNSETIFF = 0x400454ca; IFF_TAP = 0x0002; IFF_NO_PI = 0x1000
tap, veth = sys.argv[1], sys.argv[2]
fd = os.open('/dev/net/tun', os.O_RDWR)
fcntl.ioctl(fd, TUNSETIFF, struct.pack('16sH', tap.encode(), IFF_TAP | IFF_NO_PI))
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3)); s.bind((veth, 0))
to_guest = to_bridge = 0
def done(*_):
    sys.stderr.write(f'TAP_RELAY {tap} to_guest={to_guest} to_bridge={to_bridge}\n'); sys.exit(0)
signal.signal(signal.SIGTERM, done)
print('RELAY_READY', flush=True)
while True:
    r, _, _ = select.select([fd, s], [], [], 1.0)
    if fd in r:
        f = os.read(fd, 65536)
        if len(f) >= 14 and f[12:14] == b'\x81\x7d': to_guest += 1
        s.send(f)
    if s in r:
        f, addr = s.recvfrom(65536)
        if addr[2] == socket.PACKET_OUTGOING: continue
        if len(f) >= 14 and f[12:14] == b'\x81\x7d': to_bridge += 1
        os.write(fd, f)
