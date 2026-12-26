# disk_full.ctl - a fault controller as a script, no ooRexx needed.
# Load with:  ctl = mgr~loadController("controllers/disk_full.ctl")
# or by name: ctl = mgr~loadController("disk_full")
when stream.write target output.txt afterBytes 10 fail diskFull
# More shapes, commented out:
# when socket.send occurrence 2 fail socketClosed
# when command fail commandFailure 28
# arm-next stream.read fail eof
