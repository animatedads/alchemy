/* jcl_fuzz.rex -- right JCL decks with one random edit each, for JES to judge.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-21.
 *  Usage:  rexx bin/jcl_fuzz.rex SEED COUNT OUTFILE
 *  The edit falls on a JCL card (never in-stream data, never the job name):
 *  a character deleted, doubled, replaced or swapped with the next, an
 *  operand deleted or doubled, or a card deleted or doubled. Nobody has said
 *  whether the result is right: bin/jcl_oracle.rex asks JES.
 */
parse arg seed count out .
if out = "" then do; say "usage: rexx bin/jcl_fuzz.rex SEED COUNT OUTFILE"; exit 2; end
here = filespec("location", .context~package~name) || "../"
call SysFileTree here || "tests/fixtures/repair/jes_ok/*.jcl", "F.", "FO"
decks = .array~new
do k = 1 to f.0
  s = .stream~new(f.k); s~open("read"); decks~append(s~charin(1, s~chars)); s~close
end
call random , , seed
chars = "ABCXZ0159.,()'=&*-/ @"
s = .stream~new(out); s~open("write replace")
n = 0
do while n < count
  text = decks[random(1, decks~items)]
  L = .JclRepair~split(text)
  deck = .JclDeck~new(L); deck~scan
  i = random(1, L~items)
  if wordpos(deck~roles[i], "S C") = 0 then iterate
  line = L[i]~strip("T")
  from = 1
  if line~word(2) == "JOB" then from = line~wordIndex(2) - 1
  p = random(from, line~length)
  c = line~subChar(p)
  kind = random(1, 8)
  new = .array~of(line)
  select
    when kind = 1 then new[1] = line~left(p - 1) || line~substr(p + 1)
    when kind = 2 then new[1] = line~left(p) || line~substr(p)
    when kind = 3 then new[1] = line~left(p - 1) || chars~subChar(random(1, chars~length)) || line~substr(p + 1)
    when kind = 4 then if p < line~length then new[1] = line~left(p - 1) || line~subChar(p + 1) || c || line~substr(p + 2)
    when kind = 5 | kind = 6 then do
      at = line~wordIndex(line~words)
      items = jclSplitTop(line~substr(at))
      if items~items < 2 | line~pos("  ", at) > 0 then iterate
      k = random(1, items~items)
      if items[k] == "" then iterate
      part = .array~new
      do x = 1 to items~items
        if x \= k then part~append(items[x])
        else if kind = 6 then do; part~append(items[x]); part~append(items[x]); end
      end
      new[1] = line~left(at - 1) || part~makeString("L", ",")
    end
    when kind = 7 then do; if i = 1 then iterate; new = .array~new; end
    otherwise do; if i = 1 then iterate; new~append(line); end
  end
  if new~items = 1 then if new[1] == line | new[1]~length > 80 then iterate
  put = .array~new
  do k = 1 to L~items
    if k \= i then put~append(L[k])
    else do x over new
      put~append(x)
    end
  end
  n = n + 1
  d = .directory~new
  d["id"] = "Z" || right(n, 4, "0"); d["what"] = "card" i "kind" kind || ":" line~strip~left(60)~strip "=>" new~makeString("L", " + ")~strip~left(60)~strip
  d["in"] = put~makeString("L", "0a"x) || "0a"x
  s~lineout(.json~new~toJson(d)~changeStr("0a"x, " "))
end
s~close
say n "decks written to" out
::requires "RepairJcl.cls"
::requires "SlamDecisionRun.cls"
