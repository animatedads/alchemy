/* DeskTools.cls -- Cornerman desktop: the estate's own tools, run on this computer (CD08). No model is called.
 *   code      Boston Crab's ooRexx pitfall checker
 *   private   Full Nelson, through DeskGuard
 *   english   the controlled English SLAM (TechEnglish)
 * Each answers text to be shown: "# " a heading, "- " a point, anything else a paragraph, ``` around text as it is.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. The tools' own authors are named in README. */
::requires "DeskFault.cls"
::requires "PitfallChecker.cls"
::requires "TechEnglish.cls"
::requires "DeskGuard.cls"
::class DeskTools public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-29"
::method init
  expose guard english
  use strict arg guard
  english = .nil
::method names class
  return .array~of("code", "private", "english")
::method title class
  use strict arg id
  select case id
    when "code" then return "Check ooRexx code"
    when "private" then return "Look for sensitive data"
    when "english" then return "Put it in plain English"
  end
::method about class
  use strict arg id
  select case id
    when "code" then return "Finds the ooRexx traps that cost people hours: text run into a bracket, names that differ only in capitals, RESULT read too late."
    when "private" then return "Reads a text for names, numbers, keys and health or money details before you share it."
    when "english" then return "Rewrites technical text by controlled-English rules, asks what only you can know, and lists what is left."
  end
::method hint class
  use strict arg id
  select case id
    when "code" then return "Paste ooRexx code here"
    when "private" then return "Paste the text to look through"
    when "english" then return "Paste the text to rewrite"
  end
::method run unguarded
  expose guard english
  use strict arg id, text
  nl = "0a"x
  if text~strip == "" then return "There is nothing to look at yet."
  select case id
    when "code" then do
      lines = text~changeStr("0d"x, "")~makeArray(nl)
      e = rexxError(lines)
      if e == "" then out = "It compiles. It was not run."
      else out = "# It does not compile" || nl || "-" e
      call found
      return out
    end
    when "private" then do
      r = guard~check(text)
      out = ""
      if r["FOUND"]~items = 0 then out = "Nothing was found. That is not a promise that the text is safe to share: the check knows shapes and words, not people."
      else do
        out = "# This may be sensitive"
        do w over r["FOUND"]; out = out || nl || "-" w; end
      end
      if r["LIMIT"] \== "" then out = out || nl || r["LIMIT"]
      return out
    end
    when "english" then do
      if english == .nil then english = .TechEnglish~new
      r = english~work(text, .directory~new)
      out = "```" || nl || r["text"] || nl || "```"
      if r["edits"]~items > 0 then do
        out = out || nl || "# Changed"
        do e over r["edits"]
          m = ""; if \e["applied"] then m = " (suggested only: this is safety text)"
          out = out || nl || "-" e["before"] "became" e["after"] || m
        end
      end
      if r["clarify"]~items > 0 then do
        out = out || nl || "# Only you can say"
        do q over r["clarify"]; out = out || nl || '- "' || q["term"] || '":' q["question"]; end
      end
      if r["findings"]~items > 0 then do
        out = out || nl || "# Still to do"
        do f over r["findings"]; out = out || nl || '- "' || f["said"] || '":' f["why"]; end
      end
      return out
    end
  end
found:
  fs = .RexxPitfallChecker~new~check(lines)
  if fs~items = 0 then out = out || nl || "None of the known traps were found."
  else do
    out = out || nl || "# Traps found"
    do f over fs
      out = out || nl || "- Line" f~line || ":" self~trap(f~rule) || nl || "```" || nl || f~text~strip || nl || "```"
    end
  end
  return
::method trap private unguarded            -- the checker's rules (P1 to P6) in a sentence each
  use strict arg rule
  select case rule
    when "P1" then return "a string runs straight into a bracket, so ooRexx calls a routine of that name. Put || between them."
    when "P2" then return "a string runs straight into x or b, so ooRexx reads it as hexadecimal or binary. Put || between them."
    when "P3" then return "two names differ only in capitals. To ooRexx they are one variable."
    when "P4" then return "a loop uses the name of an argument, so the argument is lost."
    when "P5" then return "RESULT is read after another call has changed it. Keep the value in a name of its own."
    when "P6" then return "CALL is used on a message to an object. That stops the whole program from starting."
    otherwise return "rule" rule || "."
  end
/* Compiled, never run. A package or routine made from pasted text runs what its ::REQUIRES names, and a package runs its
 * own first lines too; so the text is cut at its directives and each piece is only translated, as a method's body is.
 * "" when all pieces translate, else "Line n: why". */
::routine rexxError public
  use strict arg lines
  piece = .array~new; from = 1; skip = .false; ending = ""
  do i = 1 to lines~items + 1
    last = i > lines~items
    if last then l = ""; else l = lines[i]
    if skip then do
      if \last & l~strip("T")~upper \== ending then iterate
      skip = .false; piece = .array~new; from = i + 1
      iterate
    end
    if \last & l~strip~left(2) \== "::" then do; piece~append(l); iterate; end
    e = translates(piece, from)
    if e \== "" then return e
    piece = .array~new; from = i + 1
    d = l~strip~substr(3)~upper
    if d~word(1) == "RESOURCE" then do
      skip = .true; ending = "::END"
      w = d~wordPos("END")
      if w > 0 then ending = d~word(w + 1)~strip("B", '"')~strip("B", "'")
    end
  end
  return ""
::routine translates
  use strict arg piece, from
  do l over piece
    if l~pos("::") > 0 then if l~changeStr(" ", "")~pos(";::") > 0 then return "Line" from || ": a directive after a semicolon is not looked at here."
  end
  signal on syntax name no
  m = .Method~new("pasted", piece)
  return ""
no:
  .DeskFault~announce("DeskTools~translates", rc, sigl, condition("O"), condition("D"))
  c = condition("O")
  why = c~message
  if why == .nil then why = c~errorText
  return "Line" (from - 1 + c~position) || ":" why
