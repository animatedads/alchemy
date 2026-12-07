# Shared RTP dev8 source provenance

- Accepted Git main at inspection: 67ec6ccb2b53b3f9ba0b6e236d8eba7c2187801c
- Base tree: packages/oorexx_rtp (dev7), 360b0d74062554b9e3d9b3dfdbc66452a48ca6e7
- Changes: G.711 A-law segment, counted RTP padding, unsigned sender timestamp wrap,
  exhaustive native codec regression and reproducible independent Autobuild gate.
- Native codec and carrier ownership unchanged; no native sockets added.
- Pending submission/acceptance. The SIP dev22 package depends on this exact dev8 source.
