/* P42hLicence.cls -- plan42 harvest: licence identification and policy gate
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * Identifies licences from their text by fixed phrases (no fuzzy scoring):
 * a phrase either appears or it does not, and the matched phrase is kept as
 * evidence.  An SPDX-License-Identifier line wins over phrase matching.
 * The gate answers STRUCTURAL (harvest by AST), BEHAVIOUR (tests and docs
 * only), DENY or UNKNOWN.  UNKNOWN is never harvested.
 *
 * This is identification, not legal advice; the policy table comes from
 * targets.json and is Tom's decision.
 */

::class P42hLicence public

::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-18"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose rules allowSet behaviourSet denySet
  use strict arg policy
  allowSet = .set~new
  behaviourSet = .set~new
  denySet = .set~new
  do id over policy["structural_allow"]
    allowSet~put(id~string)
  end
  do id over policy["behaviour_only"]
    behaviourSet~put(id~string)
  end
  do id over policy["deny"]
    denySet~put(id~string)
  end
  rules = .array~new
  /* order matters only for readability; every rule is tested */
  /* GPL family: the version line is quoted exactly from each licence text,
   * so a licence history table that merely names the GPL cannot match */
  self~rule("AGPL-3.0", "GNU AFFERO GENERAL PUBLIC LICENSE", "Version 3, 19 November 2007")
  self~rule("LGPL-3.0", "GNU LESSER GENERAL PUBLIC LICENSE", "This version of the GNU Lesser General Public License incorporates")
  self~rule("LGPL-2.1", "GNU LESSER GENERAL PUBLIC LICENSE", "Version 2.1, February 1999")
  self~rule("GPL-3.0", "GNU GENERAL PUBLIC LICENSE", "Version 3, 29 June 2007")
  self~rule("GPL-2.0", "GNU GENERAL PUBLIC LICENSE", "Version 2, June 1991")
  self~rule("SSPL-1.0", "Server Side Public License")
  self~rule("RSALv2", "Redis Source Available License")
  self~rule("BUSL-1.1", "Business Source License")
  self~rule("Elastic-2.0", "Elastic License 2.0")
  self~rule("MPL-2.0", "Mozilla Public License", "2.0")
  self~rule("EPL-2.0", "Eclipse Public License", "2.0")
  self~rule("CPL-1.0", "Common Public License Version 1.0")
  self~rule("Apache-2.0 WITH LLVM-exception", "Apache License", "LLVM Exceptions to the Apache 2.0 License")
  self~rule("Apache-2.0", "Apache License", "Version 2.0")
  self~rule("MIT", "Permission is hereby granted, free of charge, to any person obtaining")
  self~rule("BSD-3-Clause", "Redistribution and use in source and binary forms", "Neither the name")
  self~rule("BSD-3-Clause", "Redistribution and use in source and binary forms", "names of its contributors may")
  self~rule("BSD-2-Clause", "Redistribution and use in source and binary forms")
  self~rule("ISC", "Permission to use, copy, modify, and/or distribute this software for any", "provided that the above copyright notice and this permission notice appear in all copies")
  self~rule("ISC", "Permission to use, copy, modify, and distribute this software for any", "provided that the above copyright notice and this permission notice appear in all copies")
  self~rule("Zlib", "This software is provided 'as-is'", "Permission is granted to anyone to use this software for any purpose")
  self~rule("BSL-1.0", "Boost Software License - Version 1.0")
  self~rule("PSF-2.0", "PYTHON SOFTWARE FOUNDATION LICENSE VERSION 2")
  self~rule("Unlicense", "This is free and unencumbered software released into the public domain")
  self~rule("0BSD", "Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted.")
  self~rule("curl", "COPYRIGHT AND PERMISSION NOTICE", "Daniel Stenberg")
  self~rule("CC0-1.0", "CC0 1.0 Universal")
  self~rule("blessing", "May you do good and not evil")

::method rule private
  expose rules
  use strict arg spdx, phraseA, phraseB = ""
  r = .directory~new
  r["spdx"] = spdx
  r["a"] = self~fold(phraseA)
  r["b"] = self~fold(phraseB)
  rules~append(r)
  return

/* collapse whitespace, comment leaders and case so that line wrapping and
 * a licence held in a source comment cannot hide a phrase */
::method fold private
  use strict arg text
  return space(text~translate("     ", "0a0d09"x || "*#"))~lower

/* Identify every licence in one text.  Returns a Directory:
 *   ids      Array of SPDX ids found (no duplicates)
 *   evidence Array of "id: phrase" strings
 *   spdx     the SPDX-License-Identifier expression if present, else "" */
::method identify public
  expose rules
  use strict arg text
  found = .directory~new
  found["ids"] = .array~new
  found["evidence"] = .array~new
  found["spdx"] = ""
  if text == .nil then return found
  lines = text~makeArray("0a"x)
  do line over lines
    p = line~pos("SPDX-License-Identifier:")
    if p > 0 then do
      expr = line~substr(p + 24)~strip
      expr = expr~strip("T", "/")~strip("T", "*")~strip
      found["spdx"] = expr
      leave
    end
  end
  folded = self~fold(text)
  seen = .set~new
  hits = .array~new
  do r over rules
    if folded~pos(r["a"]) = 0 then iterate
    if r["b"] \= "" then do
      if folded~pos(r["b"]) = 0 then iterate
    end
    id = r["spdx"]
    if seen~hasIndex(id) then iterate
    seen~put(id)
    hits~append(r)
  end
  /* drop a weaker reading that a stronger licence text also satisfies */
  do r over hits
    if self~subsumed(r["spdx"], seen) then iterate
    found["ids"]~append(r["spdx"])
    found["evidence"]~append(r["spdx"] || ": " || r["a"]~left(50))
  end
  return found

/* A weaker rule must not fire beside the stronger one that already matched:
 * BSD-2 beside BSD-3, Apache-2.0 beside the LLVM-exception form, GPL beside
 * LGPL/AGPL, ISC beside 0BSD. */
::method subsumed private
  use strict arg id, seen
  if id = "BSD-2-Clause" then do
    if seen~hasIndex("BSD-3-Clause") then return .true
  end
  if id = "Apache-2.0" then do
    if seen~hasIndex("Apache-2.0 WITH LLVM-exception") then return .true
  end
  if id~left(4) = "GPL-" then do
    if seen~hasIndex("LGPL-3.0") then return .true
    if seen~hasIndex("LGPL-2.1") then return .true
    if seen~hasIndex("AGPL-3.0") then return .true
  end
  if id = "ISC" then do
    if seen~hasIndex("curl") then return .true
  end
  return .false

/* Gate for one repository or one file.
 *   ids     identified SPDX ids
 *   expect  the ids targets.json expects (dual licences listed together)
 * Answers a Directory: class (STRUCTURAL|BEHAVIOUR|DENY|UNKNOWN), reason. */
::method gate public
  expose allowSet behaviourSet denySet
  use strict arg ids, expect = .nil
  answer = .directory~new
  if ids~items = 0 then do
    answer["class"] = "UNKNOWN"
    answer["reason"] = "no licence text identified"
    return answer
  end
  allowedAny = .false
  worst = "STRUCTURAL"
  do id over ids
    select
      when denySet~hasIndex(id) then worst = "DENY"
      when behaviourSet~hasIndex(id) then do
        if worst \= "DENY" then worst = "BEHAVIOUR"
      end
      when allowSet~hasIndex(id) then allowedAny = .true
      otherwise do
        if worst = "STRUCTURAL" then worst = "UNKNOWN"
      end
    end
  end
  /* a dual licence offered as alternatives (expect lists both and every
   * identified id is expected) passes if any alternative is allowed */
  if worst \= "STRUCTURAL" then do
    if expect \== .nil then do
      if self~allExpected(ids, expect) then do
        if allowedAny then do
          if worst \= "DENY" then worst = "STRUCTURAL"
        end
      end
    end
  end
  answer["class"] = worst
  answer["reason"] = "identified" ids~makeString("L", ", ")
  return answer

::method allExpected private
  use strict arg ids, expect
  do id over ids
    hit = .false
    do e over expect
      if e~string = id then hit = .true
    end
    if \hit then return .false
  end
  return .true

/* Per-file header gate: first 60 lines of one source file. */
::method fileGate public
  use strict arg headText
  found = self~identify(headText)
  ids = found["ids"]
  if found["spdx"] \= "" then do
    ids = .array~new
    expr = found["spdx"]~changeStr("(", " ")~changeStr(")", " ")
    do w over expr~makeArray(" ")
      if w = "" then iterate
      if w = "OR" then iterate
      if w = "AND" then iterate
      if w = "WITH" then iterate
      if w = "LLVM-exception" then do
        ids~append("Apache-2.0 WITH LLVM-exception")
        iterate
      end
      ids~append(w~changeStr("-only", "")~changeStr("-or-later", ""))
    end
  end
  answer = .directory~new
  if ids~items = 0 then do
    answer["class"] = "INHERIT"
    answer["reason"] = "no licence named in file header"
    return answer
  end
  return self~gate(ids)
