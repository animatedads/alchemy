/* Escaping must preserve literal backslashes and parentheses in ALL PDF paths. */
parse arg out
if out == "" then out = "escape-probe.pdf"
report = .PdfFlowReport~new
report~title = "Title escape probe: (alpha) \ omega"
report~subtitle = "Subtitle escape probe: (beta) \ gamma"
report~footer = "Footer escape probe: (delta) \ epsilon"
report~addParagraph("Paragraph escape probe: (blue) \ spare")
report~addField("Field (label) \ A", "Field escape probe: (5 m) \ rack")
report~addSection("Section escape probe: (one) \ two")
report~addLink("Link escape probe: (left) \ right", "https://example.invalid/a(b)\\c")
table = .PdfTable~new(.Array~of("Item", "Value"))
table~addRow(.Array~of("Table", "Table escape probe: (red) \ hook"))
report~addTable(table)
bytes = report~render(out)
if bytes <= 0 then exit 1
say "PASS text escaping bytes="bytes
::requires 'PdfCore.cls'
