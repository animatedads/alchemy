#!/usr/bin/env rexx
/* thinking.rex -- read a model's THINKING, not its answer: take out the
   statements it quoted to itself, by the word its sentence began with.

     rexx bin/thinking.rex TRACE OUT.p42 [ANSWER.p42]

   A quoted text counts when every sentence in it has a known shape.
   The sentence around it decides what it is:
     Could / Maybe / Hmm / But / If / Or  -> an option it weighed: left out
     anything else (Need, Use, Then, Shape, ...) -> a statement it meant
   With ANSWER.p42 the result is compared with the model's own answer.

   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 29 Dec 2026. */
parse arg trace out answer .
if out == "" then do
  say "usage: rexx thinking.rex TRACE OUT.p42 [ANSWER.p42]"
  exit 1
end
if \SysFileExists(trace) then do
  say "no such file:" trace
  exit 1
end
weighed = "COULD MAYBE HMM BUT IF OR ALTERNATIVE PERHAPS"
meant = .array~new
options = .array~new
quotes = 0
drafted = 0
s = .stream~new(trace)
lines = s~arrayIn
s~close
do line over lines
  /* a line that is itself a statement: the model wrote out a draft */
  whole = line~strip
  if whole \== "" & whole~pos('"') == 0 then do
    if shaped(whole, meant) then do
      drafted = drafted + 1
      if meant~hasItem(whole) then meant~removeItem(whole)
      meant~append(whole)
      iterate
    end
  end
  inQuote = .false
  first = ""
  word = ""
  quote = ""
  atStart = .true
  do i = 1 to line~length
    ch = line~subchar(i)
    if inQuote then do
      if ch == '"' then do
        inQuote = .false
        quotes = quotes + 1
        text = quote~strip
        if shaped(text, meant) then do
          lead = first~upper~strip("B", ",:")
          if weighed~wordPos(lead) > 0 | line~substr(i + 1)~strip~left(1) == "?" then do
            if \options~hasItem(text) then options~append(text)
          end
          else do
            if meant~hasItem(text) then meant~removeItem(text)
            meant~append(text)
          end
        end
      end
      else quote = quote || ch
      iterate
    end
    if ch == '"' then do
      inQuote = .true
      quote = ""
      iterate
    end
    if atStart then do
      if ch == " " then do
        if word \== "" then do
          first = word
          atStart = .false
        end
      end
      else word = word || ch
    end
    if (ch == "." | ch == "?") & line~subchar(i + 1) == " " then do
      atStart = .true
      word = ""
    end
  end
end
say "THINKING:" lines~items "lines," quotes "quoted texts," drafted "lines that are statements of a draft"
say "MEANT:" meant~items "different statements the model meant"
say "WEIGHED:" options~items "different statements it only weighed"
o = .stream~new(out)
o~open("write replace")
o~lineOut("-- Statements taken from the thinking in" filespec("N", trace)", in the order the model last meant them.")
do text over meant
  o~lineOut(text)
end
o~close
if answer \== "" then do
  a = .stream~new(answer)
  said = a~arrayIn
  a~close
  inBoth = 0
  missing = .array~new
  do text over said
    if text~strip == "" | text~left(2) == "--" then iterate
    if meant~hasItem(text~strip) then inBoth = inBoth + 1
    else missing~append(text~strip)
  end
  extra = .array~new
  do text over meant
    if \said~hasItem(text) then extra~append(text)
  end
  say "ANSWER:" inBoth "of the answer's lines are in the thinking, word for word"
  do text over missing
    say "  only in the answer:" text
  end
  do text over extra
    say "  only in the thinking:" text
  end
  do text over options
    if said~hasItem(text) then say "  weighed, then used:" text
  end
end
exit 0

/* .true when every sentence of the text has a known shape, read after
   the statements the model already meant */
shaped: procedure
  use arg text, meant
  if text~right(1) \== "." then return .false
  if text~words < 3 then return .false
  if text~pos("NAME") > 0 | text~pos("ACTION") > 0 | text~pos(" X ") > 0 | text~pos("NUMBER") > 0 | text~pos("THING") > 0 then return .false
  all = ""
  count = 0
  do line over meant
    if line == text then iterate
    all = all || line || "0a"x
    count = count + 1
  end
  reader = .P42Reader~new
  model = reader~read(all || text)
  do q over model~questions
    if q~pos("line" count + 1":") > 0 & q~pos("I do not know this statement") > 0 then return .false
  end
  return .true

::requires "../src/Plan42Statements.cls"
