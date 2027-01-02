/* TariffBook.cls -- the UK list of commodity codes in NoSQLServer, searched with the text extender.
 *  book = .TariffBook~open(FILE, DATA)     FILE is made from the lists in the folder DATA when it is not there
 *  book~find("electric kettle")            headings that may fit, the best first, each with the words that led to it
 *  book~below("8516")                      what is under a code; book~path("8516797000") the way down to it
 *  A book opened with .TariffBook~ofPlace(PLACE, .false) has the codes only, needs no FILE and makes none: all but find works.
 *  It names candidates. It does not classify: HMRC gives a binding ruling, and the one who declares answers for the code.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. Lists: Department for Business and Trade and HMRC, Open Government Licence v3.0. */
::class TariffBook public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::attribute made get
::attribute list get
::attribute place get
::attribute searchable get
::method open class
  use strict arg file = (self~home), data = (self~data)
  return self~new(file, data)
/* the places that have a list, and the book of one */
::constant PLACES "UK EU US AU"
::method ofPlace class
  use strict arg place, words = .true
  return self~new(self~home(place), self~data(place), words)
/* the lists of this package: beside its src folder; the UK in data itself, the others in a folder of their own */
::method data class
  use strict arg place = "UK"
  file = .context~package~name; file = file~left(file~lastPos("/") - 1)"/../data"; if place == "UK" then return file; return file"/"place~lower
/* where the book of this node is: TRADE_TARIFF_BOOK, else the folder book of this package; for the others with .eu, .us and .au behind it */
::method home class
  use strict arg place = "UK"
  file = value("TRADE_TARIFF_BOOK", , "ENVIRONMENT"); if file == "" then do; file = .context~package~name; file = file~left(file~lastPos("/") - 1)"/../book/tariff"; end
  if place == "UK" then return file; return file"."place~lower
/* the six-digit codes of a list, in order, without those of chapters 98 and 99 */
::method sixDigits class
  use strict arg data = (self~data)
  s = .Stream~new(data"/codes.tsv"); x = s~open("read"); x = s~lineIn; out = .Set~new
  do while s~lines > 0; parse value s~lineIn with "09"x code "09"x suffix "09"x; if suffix == "80" & code~left(2) << "98" & code~substr(5, 2) \== "00" then out~put(code~left(6)); end
  s~close; return out~allIndexes~sort
/* is there a book of this list? Nothing is made */
::method ready class
  use strict arg file = (self~home), data = (self~data)
  if \SysFileExists(file".ready") then return .false
  s = .Stream~new(file".ready"); x = s~open("read"); was = s~lineIn; s~close; s = .Stream~new(data"/list.txt"); x = s~open("read"); list = s~lineIn; s~close
  return was == list
::method init
  expose sql tx lines kids first last data made list place engine searchable
  use strict arg file, data, searchable = .true
  self~readCodes
  /* FILE.ready says from which list the book was made, and is written last. A book that is half made or of another list is made again, under a
     name of this process, so that two that start at once do not write into one file. */
  s = .Stream~new(data"/list.txt"); x = s~open("read"); list = s~lineIn; s~close; was = ""; place = list~word(1)
  if \searchable then do; made = .false; return; end
  if SysFileExists(file".ready") then do; s = .Stream~new(file".ready"); x = s~open("read"); was = s~lineIn; s~close; end
  made = was \== list
  if made then do
    own = file"."SysQueryProcess("PID"); ends = .Array~of("", ".words", ".headings", ".db2.yaml")
    engine = .SQLiteWritableDatabaseEngine~create(own); sql = .NoSQLServerDB2Personality~new(engine, "TRADE"); self~fill; self~index(own); drop sql tx
    do x over .Array~of(".ready")~~appendAll(ends); if SysFileExists(file || x) then y = SysFileDelete(file || x); end
    do x over ends; if SysFileExists(own || x) then do; y = SysFileMove(own || x, file || x); if y \= 0 then raise syntax 93.900 array("the book cannot be put in its place:" y); end; end
    s = .Stream~new(file".ready"); x = s~open("write replace"); s~lineOut(list); s~close
  end
  engine = .SQLiteWritableDatabaseEngine~new(file)
  sql = .NoSQLServerDB2Personality~new(engine, "TRADE")
  self~index(file)
/* one text extender for the process: the SQL functions of a process belong to one. So each place has tables of its own names */
::method index private
  expose sql tx data place
  use strict arg file
  tx = self~class~extender; x = tx~addThesaurus("trade_"place~lower, data"/own_words.txt")
  do t over .Array~of("WORDS_"place file".words", "HEADINGS_"place file".headings"); parse var t table where; if tx~columns~items > 0 then do k over tx~columns; if self~isOf(k, table) then do; x = tx~disableTextColumn(table, "FINDS"); leave; end; end
    x = tx~enableTextColumn(sql, table, "FINDS", "LINGUISTIC", where); end
::method isOf private
  use strict arg k, table
  return k~string~upper == (table".FINDS")~upper
::method extender class
  expose tx
  if \var("TX") then do; tx = .TextExtender~new; tx~enableDatabase(.SQLFunctionRegistry); end
  return tx
/* the list itself stays in memory, as its 26,000 lines: an object for each would take many times as much. An object is made when one is asked for */
::method readCodes private
  expose lines kids first last data
  lines = .StringTable~new; kids = .StringTable~new; first = .StringTable~new; last = .StringTable~new; tab = "09"x
  in = .Stream~new(data"/codes.tsv"); if in~open("read") \== "READY:" then raise syntax 93.900 array("no list of codes in" data); x = in~lineIn
  do while in~lines > 0
    z = in~lineIn; parse var z sid (tab) code (tab) suffix (tab) parent (tab) .
    lines[sid] = z
    if kids~hasIndex(parent) then kids[parent] = kids[parent] sid; else kids[parent] = sid
    if suffix == "80" then if \first~hasIndex(code) then first[code] = sid; if suffix == "80" then last[code] = sid   -- 8516790000 in the US is both 8516.79 and 8516.79.00.00
  end
  in~close
  /* in Australia the statistical code of two digits follows the eight: where there is one only, 0409.00.00 and 0409.00.00.25 are one line */
  if SysFileExists(data"/alias.tsv") then do; in = .Stream~new(data"/alias.tsv"); x = in~open("read"); x = in~lineIn; do while in~lines > 0; parse value in~lineIn with code (tab) sid; if \first~hasIndex(code) then do; first[code] = sid; last[code] = sid; end; end; in~close; end
::method bySid private
  expose lines
  use strict arg sid
  if \lines~hasIndex(sid) then return .nil
  parse value lines[sid] with sid "09"x code "09"x suffix "09"x parent "09"x from "09"x says; return .TariffCode~new(sid, code, suffix, parent, from, says)
::method fill private
  expose sql kids first data place
  self~must("CREATE TABLE WORDS_"place" (ID INTEGER PRIMARY KEY, CODE VARCHAR(10), WORDS VARCHAR(600), FINDS VARCHAR(600))")
  self~must("CREATE TABLE HEADINGS_"place" (ID INTEGER PRIMARY KEY, CODE VARCHAR(10), FINDS VARCHAR(200000))")
  in = .Stream~new(data"/words.tsv"); x = in~open("read"); x = in~lineIn; rows = .Array~new; n = 0
  do while in~lines > 0
    parse value in~lineIn with words "09"x code "09"x .; n = n + 1
    rows~append(self~row(n, code, .TariffWords~without(words), words))
  end
  in~close
  /* the list's own short titles are everyday words too: "Vacuum cleaners", "Umbrellas and sun umbrellas" */
  do code over first~allIndexes~sort
    if code~right(4) \== "0000" | code~substr(3, 2) == "00" | code~left(2) == "98" then iterate
    do part over self~bySid(first[code])~says~makeArray(";")
      part = .TariffWords~without(part); if part == "" | part~length > 90 | part~left(5) == "other" | part~left(5) == "parts" then iterate
      n = n + 1; rows~append(self~row(n, code, part, part))
    end
  end
  self~putAll("WORDS_"place, rows); rows = .Array~new
  do code over first~allIndexes~sort
    if code~right(6) \== "000000" | code~substr(3, 2) == "00" | code~left(2) == "98" then iterate   -- 98 is no kind of goods
    seen = .Set~new; text = .MutableBuffer~new
    do c over self~under(self~bySid(first[code])); s = .TariffWords~without(c~says); if \seen~hasIndex(s~lower) then do; seen~put(s~lower); text~append(s". "); end; end
    rows~append(self~row(code~left(4)~strip("L", "0"), code, text~string))
  end
  self~putAll("HEADINGS_"place, rows)
::method row private
  use strict arg id, code, finds, words = (.nil)
  r = .Table~new; r["ID"] = id; r["CODE"] = code; r["FINDS"] = finds; if words \== .nil then r["WORDS"] = words; return r
/* the rows go to the engine as rows. As SQL text they took most of the time of making a book: 13 of 16 seconds here */
::method putAll private
  expose engine
  use strict arg name, rows
  x = engine~insertMany(name, rows); if \x~isA(.DatabaseResult) then return
  if x~status \== "SUCCESS" & x~status \== "COMMITTED" then raise syntax 93.900 array("the book was not written:" x~status x~message)
::method must private
  expose sql
  use strict arg text
  r = sql~execute(text); if r~status \== "SUCCESS" then raise syntax 93.900 array("the book cannot answer:" r~message)
  return r~rows
::method lit private
  use strict arg text
  return "'" || text~changeStr("'", "''") || "'"
/* a code and all that is below it */
::method under private
  expose kids
  use strict arg c
  out = .Array~of(c); i = 1
  do while i <= out~items; if kids~hasIndex(out[i]~sid) then do k over kids[out[i]~sid]~makeArray(" "); out~append(self~bySid(k)); end; i = i + 1; end
  return out
/* the day of the list */
::method day
  expose list
  parse var list "as it is on " day .; return day~strip("T", ";")
/* ---- asking ---- */
/* headings that may fit: directories code, title, score, how, words (what led there). how: WORDS the list has these words; ALIKE only words
   of like meaning, a wider word or a likely spelling were found, so look twice. */
::method find
  expose tx place searchable
  use strict arg goods, limit = 5
  if \searchable then raise syntax 93.900 array("this book was opened without its words")
  goods = .TariffWords~plain(goods); real = .false; do w over goods~makeArray(" "); if \tx~language~isStop(w~lower) then real = .true; end
  if \real then return .Array~new
  best = .StringTable~new; main = .TariffWords~main(goods)
  n = self~ask(best, 'IS ABOUT "'goods'"', 1, .true, main)
  name = .TariffWords~name(goods); if name~words > 1 then n = n + self~ask(best, '"'name'"', 1.15, .true, main)   -- "washing machine" side by side
  do own over .Set~of(goods~lower, name~lower, main~lower); n = n + self~ask(best, 'THESAURUS "trade_'place~lower'" EXPAND "SYN" TERM OF "'own'"', 1, .false); end
  if main \== goods then n = n + self~ask(best, '"'main'"', 0.7, .true, main)
  how = "WORDS"
  if n = 0 then do; how = "ALIKE"; way = self~alike(main); if way \== "" then n = self~ask(best, way, 0.7, .false); end
  keys = .Array~new; do k over best~allIndexes; keys~append(format(9 - best[k]["score"], 1, 4) k); end
  out = .Array~new
  do z over keys~sort; if out~items = limit then leave; b = best[z~word(2)]; b["how"] = how; out~append(b); end
  return out
/* adds to best what the argument finds, and gives how many everyday words it found. A short entry says more than a long one that has the
   same words: "bicycles" is nearer to bicycles than "bicycle accessories". */
::method ask private
  expose place
  use strict arg best, argument, worth, texts, main = ""
  /* words side by side are one place; the goods may have several words, and an entry with all of them is worth more */
  side = 1; wanted = 1; if argument~left(1) == '"' then side = argument~words; else if argument~left(8) == "IS ABOUT" then wanted = .TariffWords~size(argument~substr(10)~strip("B", '"'))
  if side > 1 then wanted = side
  a = self~lit(argument); found = .StringTable~new; n = 0
  do r over self~must("SELECT CODE, WORDS, FINDS, RANK(FINDS,"a") AS R, NO_OF_MATCHES(FINDS,"a") AS M FROM WORDS_"place" WHERE CONTAINS(FINDS,"a") = 1 ORDER BY R DESC FETCH FIRST 120 ROWS ONLY")
    k = r["CODE"]~left(4); if k~right(2) == "00" then iterate
    n = n + 1; size = .TariffWords~size(r["FINDS"]); m = r["M"] * side; near = worth * r["R"] * (0.4 + 0.6 * min(1, m / size)); if wanted > 1 & m >= wanted then near = near * 1.4
    if main \== "" then if \.TariffWords~same(.TariffWords~thing(r["FINDS"]), main) then near = near * 0.65
    if \found~hasIndex(k) then found[k] = .Array~new; found[k]~append(format(near, 1, 4) r["CODE"] r["WORDS"])
  end
  do k over found~allIndexes
    b = self~entry(best, k); hits = found[k]~sortWith(.DescendingComparator~new); top = hits[1]~word(1) + 0.03 * min(5, hits~items - 1)
    if top > b["near"] then do; b["score"] = b["score"] - b["near"] + top; b["near"] = top; b["deep"] = hits[1]~word(2); b["words"]~empty; do h over hits; if b["words"]~items < 3 then b["words"]~append(h~subWord(3)); end; end
  end
  if texts then do r over self~must("SELECT CODE, RANK(FINDS,"a") AS R FROM HEADINGS_"place" WHERE CONTAINS(FINDS,"a") = 1 ORDER BY R DESC FETCH FIRST 30 ROWS ONLY")
    b = self~entry(best, r["CODE"]~left(4)); new = 0.35 * worth * r["R"]; if new > b["text"] then do; b["score"] = b["score"] - b["text"] + new; b["text"] = new; end
  end
  return n
::method entry private
  expose first
  use strict arg best, k
  if best~hasIndex(k) then return best[k]
  b = .Directory~new; b["code"] = k; b["title"] = ""; if first~hasIndex(k"000000") then b["title"] = self~bySid(first[k"000000"])~says
  b["score"] = 0; b["near"] = 0; b["text"] = 0; b["words"] = .Array~new; b["deep"] = ""; best[k] = b
  return b
/* the list does not have the words: words of like meaning, then a wider word, then a likely spelling, for the last word that can be found so */
::method alike private
  expose place
  use strict arg goods
  w = goods~makeArray(" "); parts = .Array~new
  do i = w~items to 1 by -1
    t = w[i]; if t~length < 3 then iterate
    do way over .Array~of('SYNONYM FORM OF "'t'"', 'THESAURUS "wordnet" COUNT "1" EXPAND "BT" TERM OF "'t'"', 'FUZZY FORM OF 4 "'t'"')
      r = self~must("SELECT COUNT(*) AS N FROM WORDS_"place" WHERE CONTAINS(FINDS,"self~lit(way)") = 1")
      if r[1]["N"] > 0 then return way
    end
  end
  return ""
/* ---- the tree ---- */
::method code
  expose last
  use strict arg code
  code = code~translate("", " .")~space(0)~left(10, "0"); if last~hasIndex(code) then return self~bySid(last[code])
  return .nil
::method below
  expose kids
  use strict arg code
  c = self~code(code); if c == .nil then return .nil
  out = .Array~new; if kids~hasIndex(c~sid) then do k over kids[c~sid]~makeArray(" "); out~append(self~bySid(k)); end; return out
::method isFinal
  expose kids
  use strict arg c
  return c~suffix == "80" & \kids~hasIndex(c~sid)
::method path
  use strict arg code
  c = self~code(code); if c == .nil then return .nil
  out = .Array~new; do while c \== .nil; out~insert(c, .nil); c = self~bySid(c~parent); end
  return out

::class TariffCode public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::attribute sid get
::attribute code get
::attribute suffix get
::attribute parent get
::attribute from get
::attribute says get
::method init
  expose sid code suffix parent from says
  use strict arg sid, code, suffix, parent, from, says

/* what a text says that it does not mean must not be found */
::class TariffWords public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::method without class
  use strict arg text
  t = text~lower~changeStr("non-", "non")
  do cut over .Array~of("other than", "excluding", "(excl", "excl.", "except", "not including", "without")
    do forever
      p = t~pos(cut); if p = 0 then leave
      e = t~verify(";.:)", "M", p + cut~length); if e = 0 then e = t~length + 1
      t = t~left(p - 1) t~substr(e)
    end
  end
  return t~space
/* what it is called, without what it is for, made of or sold with */
::method name class
  use strict arg text
  out = ""
  do w over text~makeArray(" "); if wordPos(w~lower, "for with in of from to made by and or without") > 0 then leave; out = out w; end
  if out == "" then return text; return out~strip
/* the thing itself: the last word before what it is for, made of or sold with */
::method main class
  use strict arg text
  out = ""
  do w over text~makeArray(" "); if wordPos(w~lower, "for with in of from to made by and or without") > 0 then leave; out = w; end
  if out == "" then return text
  return out
/* what an everyday entry is an entry of: "kettles, electric" and "footwear - canvas" name it first, "duvet covers" last */
::method thing class
  use strict arg entry
  entry = entry~changeStr(" - ", ",")~changeStr(";", ",")~changeStr("(", ","); parse var entry one "," .
  return self~main(one~space)
::method same class
  use strict arg one, two
  return self~stem(one) == self~stem(two)
::method stem class private
  use strict arg w
  w = w~lower~strip("B", ".'()")
  if w~right(3) == "ies" then return w~left(w~length - 3)"y"; if w~length > 4 & wordPos(w~right(3), "hes ses xes zes") > 0 then return w~left(w~length - 2)
  if w~right(1) == "s" & w~right(2) \== "ss" then return w~left(w~length - 1); return w
::method size class
  use strict arg text
  n = 0; do w over text~translate("  ", ",;")~makeArray(" "); if wordPos(w~strip("B", ".()"), "a an the of for and or in with to other - not whether but on by") = 0 then if w \== "" then n = n + 1; end
  return max(1, n)
/* the words of what was asked: letters, digits and bytes above 127; "" when there is none */
::method plain class
  use strict arg text
  keep = xrange("a", "z") || xrange("A", "Z") || xrange("0", "9") || xrange("80"x, "FF"x) || "-'"
  junk = xrange("00"x, "FF"x)~changeStr("'", "")~changeStr("-", ""); do c over keep~makeArray(""); junk = junk~changeStr(c, ""); end
  out = ""; do w over text~left(min(400, text~length))~translate("", junk)~space~makeArray(" "); w = w~strip("B", "-'"); if w \== "" & out~length + w~length < 200 then out = out w; end
  return out~strip
::requires "NoSQLServerSQLiteWritable.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "TextExtender.cls"
