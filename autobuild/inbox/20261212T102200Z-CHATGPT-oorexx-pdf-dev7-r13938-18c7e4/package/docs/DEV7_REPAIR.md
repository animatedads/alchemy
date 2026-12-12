# PDF dev7 repair and qualification

Architecture: Tom Dyer. Fault identification: Claude (Fable 5.2), 17 November 2026.
Implementation and r13938 tests: ChatGPT (GPT-6), 12 December 2026.

1. GitHub main PdfCore.cls lacked the closing quote on fontResources, causing a syntax error.
   The archived dev6 release already contained that fix; the main blob SHA was
   3c14365ae43b31079aea73bc5b7bc7ff9e9a4a78.
2. PdfText~escape used C-style escape literals, incorrect in Rexx. It now uses
   Rexx strings, preserving literal parentheses and backslashes in PDF output.
3. PdfFlowReport~resolvedWidths eagerly evaluated requested~items even when
   requested was .nil. The null check now happens before the method call.

Local r13938 PASS: core, flow, advanced, rich, escaped strings (9 pdftotext probes),
emulator job interface, managed Unicode, and mixed-script fallback.
pdfinfo, pdffonts and pdftotext were independent readers on the qualification host.

Estate emulator: examples/PdfEscapeJob.cls, pdf_escape_cases.txt and
pdf_escape_emulator.scn provide a UK-RESIDENT job with live MI kill.
No full emulator run has been claimed. See examples/EMULATOR.md.

Runtime dependencies: Alchemy oorexx_font_manager dev4, no vendor source copy.
Managed-font qualification additionally needs Fontconfig, fontTools and pyftsubset.
