# notNotes to Monday 4 January 2027

Architecture: Tom Dyer. Plan written by Claude (Opus 5.6), 31 Dec 2026. The order is Claude's; Tom's word or a
report from his phone comes before all of it. Tom, 31 Dec 2026: "a working desktop and phone app which can be
shown to people in practice" and "you have until Monday to make the best notes application lotus never shipped".

Done: 0.1-dev6 (designs, rules, Ask, people, journal, PDF and spreadsheets, phone and desktop layouts).

1. DESKTOP FOR REAL. Run it on the Java renderer (packages/oorexx_oodialog_java, java is in the workspace) and on
   Qt6 (oodialog-qt6 of animatedads/oorexx, if Qt6 can be had here); make it start with one command; let the window
   be resized. Use the Foreign Runtime crypto provider where there is one (Tom's standing rule), else as now.
2. TWO DEVICES. Replication between two notNotes programs: first by a file one gives and the other takes, then over a
   socket. The design goes with the documents. Say what a stranger on the network could do before offering it.
3. THE RULE, SEEN. OodFlowChart (ooDialog Designer) for a rule and the path it took on a document; OodRichEdit for
   the source on a desktop. Read sphere oodialog-designer, articles flowchart and richedit.
4. THE FORM, LAID OUT. A notNotes form written as an ooDialog Designer program and its layout read back.
5. FOR A SHOWING. A walk of ten minutes that uses every part, tried from the start on an empty data folder; numbers
   as numbers in a spreadsheet; a view with totals; attachments (the core has external documents).
Asked of others: change a reference (REQ-00017539, core), password on native views (REQ-00018173, android), which
password authority on a phone (REQ-00018165, clarify).

Rules: the ten in HANDOVER.md. Test on the archive itself (tests/run_tests.rex OODIALOG_WASM_DIR), look at every new
screen, and say where each result was seen.
