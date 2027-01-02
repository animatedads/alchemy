/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesChart.cls: the window of a rule's flow chart.  The chart itself is */
/* OodFlowChart of the ooDialog Designer, unchanged.  It is a good deal of    */
/* program, so the screens load this file when a chart is first asked for.    */

::class NotNotesChartDialog public subclass UserDialog inherit NotNotesScreen OodFlowChartHost
::constant ID_CHART 100
::constant ID_SAID  101
::method init
  expose text said wide
  use strict arg title, text, said
  self~init:super
  self~noAutoDetection
  wide = self~class~layout == "WIDE"
  if wide then self~create(6, 6, 440, 300, title, "CENTER")
  else self~create(6, 6, 220, 300, title, "CENTER")
::method defineDialog
  expose wide
  width = 208
  if wide then width = 428
  self~defineFlowChart(self~ID_CHART, 6, 6, width, 236)
  self~createEdit(self~ID_SAID, 6, 246, width, 26, "MULTILINE READONLY")
  self~createPushButton(IDOK, width - 68, 276, 74, 20, "DEFAULT", "Close")
::method initDialog
  expose text said
  self~newEdit(self~ID_SAID)~setText(said)
  parts = .NotNotesRuleChart~partsOf(text)
  graph = .OodFlowGraph~new
  hasWay = .false                    -- .true: the way of one document is in it
  do node over parts["NODES"]
    if node~state \== "" then hasWay = .true
  end
  do node over parts["NODES"]
    drawn = graph~addNode(node~id, node~kind, node~text)
    drawn~state = node~state
    /* an ending: grey when the document did not come to it, red when it is a refusal */
    if node~kind == "END" then select
      when hasWay & node~state == "" then drawn~fill = .OodFlowStyle~rgb(236, 236, 236)
      when node~text~startsWith("Not good") then drawn~fill = .OodFlowStyle~rgb(250, 205, 205)
      otherwise nop
    end
  end
  do edge over parts["EDGES"]
    drawn = graph~addEdge(edge~from, edge~to, edge~label)
    if edge~taken then drawn~state = "TAKEN"
  end
  self~flowChart(self~ID_CHART, graph)
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "ooDialog.cls"
::requires "NotNotesScreen.cls"
::requires "NotNotesRuleChart.cls"
::requires "OodFlowChart.cls"
