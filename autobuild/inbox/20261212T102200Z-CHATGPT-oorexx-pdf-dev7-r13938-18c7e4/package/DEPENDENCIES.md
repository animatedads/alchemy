# Dependencies

Runtime:
- Open Object Rexx 5.3.0 r13938 qualification baseline.
- Alchemy oorexx_font_manager v0.1-dev4 for managed fonts and class requires.
- pdfinfo and pdftotext for mandatory independent PDF qualification.

Optional managed-font provider tools:
- Fontconfig (fc-list, fc-match)
- Python fontTools and pyftsubset
- pdffonts for CID/ToUnicode inspection

The Helvetica PDF runtime does not shell out for PDF generation.
The managed-font Font Manager is a separate dependency; do not vendor its source.
Grid Emulator scenario needs rexxos_grid_emulator v0.1-dev17 and its declared estate dependencies.
