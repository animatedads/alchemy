# Speech dev16 qualification

Adds an optional S16LE PCM frame boundary for existing source and sink
objects. Tests cover rounded limits, byte-preserving transfer, END,
undersized limits, malformed tails, cleanup and mismatched artifact size.

The boundary uses local PCM artifact references. It does not qualify live
Azure, device, SIP signalling, RTP transmission, HTTPS or LDAP operation.
