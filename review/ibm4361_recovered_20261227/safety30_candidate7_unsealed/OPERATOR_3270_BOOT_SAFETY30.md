# Safety30 candidate3 — connected 3270 master-console boot experiment

The exact Jay Maynard February 2003 turnkey contains `os360mvt/html/iplmvt.html`.
Its sample MVT boot explicitly says the messages after `ipl 350` are seen on
the **3270 console**, beginning with `IEA218I ... ASSUMED S370` and
`IEA101A SPECIFY SYSTEM PARAMETERS FOR RELEASE 21.8F MVT`, to which the
operator initially just presses Enter.

The exact `mvt.cnf` defines 00C0-00C7 as 3270 devices and 001F as a 3215.
Safety29 listened only to 001F.  Candidate3 therefore adds an emulator-owned
local non-SNA `IBM3270Device`, attaches a connected 00C0 before IPL, captures
all outbound datastreams byte-exact, and permits real channel Read
Buffer/Read Modified to block until operator input arrives.

This is deliberately not a TN3270 server.  Network/UI presentation stays
outside the guest device model.  The device CCW surface follows the Hercules
2.17.1 `console.c` bundled in the same turnkey: local Write, Erase/Write,
Erase/Write Alternate, Erase All Unprotected, Read Buffer, Read Modified,
NOP/Select, Sense, and Sense ID.  Sense ID uses Hercules' 3274-1D control-unit
and 3278-2 device identity.

For the first boot experiment, ENTER is supplied only after the guest has
actually written the exact `IEA101A` marker and has a 3270 read pending.  No
MVT memory is poked by the host.
