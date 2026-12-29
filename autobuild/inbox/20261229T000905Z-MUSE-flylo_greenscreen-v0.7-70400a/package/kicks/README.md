# FlyLo in KICKS on AlchemyOS3xx overlays (v0.7)

Architecture: Tom Dyer. Transaction FLYL, program FLYKICK
(ANS COBOL 1968 subset, EXEC KICKS), mapset FLYKMAP
(MENMAP menu + PAXDTL passenger detail, 24x80 BMS).

Witnessed 28 Dec 2026 on ~/workspace/os3xx-overlays
(TK5 Update 6 + overlays, 40-kicks works):
- KIKMAPS map build: COPY/BMAP/ASM/LINKMAP/COBMAP/GCCMAP
  all COND CODE 0000.
- K2KCOBCL compile + LKED COND CODE 0000.
- KIKPCT1$ entry FLYL->FLYKICK and KIKPPT1$ entries
  FLYKICK (CMDLVL) + FLYKMAP (MAP) added before TYPE=FINAL,
  tables reassembled into SKIKLOAD.
- Terminal: TSO logon, EXEC KICKS clist, CLEAR, FLYL,
  menu shown, option 11 seat 1D, passenger detail shown
  (Alfie Henderson, medical in full over two lines),
  PF12 back to menu. Screens in screens/*.txt/.svg,
  log excerpt in RESULT.log.

Run: kicks/run.sh kicks/map.deck kicks/pgm.deck TABLES SCREEN
from the overlay aos.state (one machine run; state is not
persisted between runs except flylo.state saved at end).

Limits: six manifest records held in program table
(1D 1E 2D 4A 7A 28B, verbatim from data/passengers.csv,
GBP for pound sign); full 180 load is mvs68/FLLOAD68.
No file update from KICKS yet. PF3 end path not witnessed
(ended.txt shows KICKS invalid-attention after PF12 return
sequence in first run); menu/detail/PF12 are witnessed.
