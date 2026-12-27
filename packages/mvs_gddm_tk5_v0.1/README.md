# Clean-room GDDM for MVS 3.8j TK5, v0.1

Architecture: Tom Dyer. Code: Muse, 27 December 2026. Lane: gddm.

Host-side GDDM libraries for TK5 on Hercules: FSINIT/FSTERM, GSCLR,
GSMOVE, GSLINE, GSCOL, GSCHAR, GSWAIT, GSSEG, GSSEND and CALL GDDM,
assembled and linked on TK5 itself. Output is 3270 structured-field
records (WSF safe subset, 720x384 picture) replayable by the terminal
machine witness. Clean room: published API names and shapes only, no
IBM code or manual text. Limits are named in GDDM-DESIGN.md: integer
coordinates, no ICU/PGF/fill/arc/markers/input yet, CALL GDDM codes
are this package's table pending IBM function-code confirmation.
