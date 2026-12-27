# Jay Maynard OS/360 MVT hardware topology — Safety30 candidate

Authority source: `TURNKEYMVTJAY1(1).zip`, SHA-256
`f2e5a31c26267284c9d77d7b106c7a65d1f2d4f0767d5ca70f99ebff6a350d7d`.
The exact configuration is `os360mvt/mvt.cnf`, SHA-256
`741c7d19cf29ed2718d8638cf8a77b0c47d7a208a4e08c29b90b0256edb57dc1`.

The actual supplied configuration declares:

```
000C 2501  * intrq
0280 3420  *
0350 3330  dasd/mvtres.350
000D 3525  pch00d.txt ascii
000E 1403  prt00e.txt
001E 1403  mvtlog.txt
0150 3330  dasd/sysres.150
0151 3330  dasd/work01.151
0152 3330  dasd/herc01.152
0153 3330  dasd/spool1.153
0351 3330  dasd/dlib01.351
0352 3330  dasd/work02.352
001F 3215
00C0-00C7 3270
```

Safety29's long-run harness attached only 0350 and 001F.  Safety30 candidate
therefore first changes **observability and supplied-media topology**, not guest
semantics: all seven supplied 3330 images are attached with exact digests, and
001F remains the real IBM3215Device.  Device families for which this emulator
does not yet have a qualified implementation (2501, 3525, 1403, 3420, 3270)
remain absent rather than being faked.

The topology probe records every SIO/TIO/TCH attempt as
`kind/address/attached/CC`.  This distinguishes a genuine CPU loop from a guest
polling an unattached or busy device.  It also records real 3215 output but does
not synthesize operator messages or responses.

Exact supplied DASD SHA-256 values:

```
0350 MVTRES  095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49
0150 SYSRES  27a78b1408545b2a021e3c7f11a9ab309b3e73bec2bcbc090f4540df63656a68
0151 WORK01  92c6e32081959a9ecd3f5c76181a05caae213b8dcf1a73bb25e0f65cb9c8e4b5
0152 HERC01  b94f7d797920f1460e217225ef5847f99f3ce834808a6c39dbab1928a5677a24
0153 SPOOL1  d32e6589139cfa2310f2542d4ee4526ab820c8f155b8574df1951f478d292fbf
0351 DLIB01  f0154182d3eddd80a343b323197a5cb70288728365a1d86c306320de2ba99a65
0352 WORK02  b10f01cec8f09e091ab09e33721966118b3590ff1dc3cdaca9bf021ea79a173b
```

The first 1,000-tick smoke test with the full supplied DASD topology reached
ICOUNT 230332 with status OK.  It observed 75 I/O instructions, all against
0350: 6 SIO starts, one idle TIO, six completion-status TIOs and 62 busy TIOs.
No console output occurred in this bounded smoke.  Thus there is no evidence
*yet* that another configured device is causal; the longer topology run is the
experiment that can establish that.
