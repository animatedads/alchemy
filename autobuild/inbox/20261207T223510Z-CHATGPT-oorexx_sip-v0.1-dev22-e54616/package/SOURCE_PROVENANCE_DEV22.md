# SIP dev22 source provenance

- Estate Git main inspected: 67ec6ccb2b53b3f9ba0b6e236d8eba7c2187801c.
- Base: locally qualified but not yet accepted SIP dev21 delivery, archive SHA-256
  867ce74f4b3e149e1fb30c03d608193a4159f73e2144f9d824b2672f90ad6bfa.
  Retains all dev21 zonal admission and previous cryptography changes.
- RTP dependency: paired dev8 candidate based on accepted tree
  360b0d74062554b9e3d9b3dfdbc66452a48ca6e7. Requires acceptance first.
- Speech compatibility: exact accepted dev13 tree
  aaf7f2dd1221d5010d86fa033e4ca410dc7d2868.
- Changes: per-call independently paced memory PCM stream, ACK confirmation and
  teardown ownership; actual bidirectional Python and JAIN-SIP/BSF4ooRexx
  independent peers. No Speech provider, credential or audio recording bundled.
- Qualification records are local evidence, not Autobuild acceptance.
