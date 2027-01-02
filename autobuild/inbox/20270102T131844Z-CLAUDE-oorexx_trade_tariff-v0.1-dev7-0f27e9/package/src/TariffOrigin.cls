/* TariffOrigin.cls -- which scheme of preference a country has with the UK or the EU, what proof it takes, and where they are here, the product rules.
 *  o = .TariffOrigin~new;  s = o~schemes("UK", "FR");  r = o~rules(s[1], "870380")
 *  It says what a rule is, never whether goods meet it. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::class TariffOrigin public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2027-01-02"
::attribute all get
::method init
  expose all kept folder notes day gaps
  use strict arg data = (.TariffBook~data)
  all = .Array~new; kept = .Directory~new; folder = data"/origin/"; tab = "09"x
  said = .StringTable~new; do z over self~lines(data"/origin_sources.tsv"); parse var z k (tab) says (tab) at; d = .Directory~new; d["says"] = says; d["at"] = at; said[k] = d; end
  gaps = .StringTable~new; do z over self~lines(data"/origin_gaps.tsv"); parse var z k (tab) c (tab) n; gaps[k"/"c] = n; end
  do z over self~lines(data"/origin.tsv")~~appendAll(self~lines(data"/au/origin.tsv"))
    parse var z place (tab) k (tab) title (tab) countries (tab) one (tab) proofs (tab) links (tab) doc (tab) rules (tab) source (tab) why
    d = .Directory~new; d["place"] = place; d["scheme"] = k; d["title"] = title; d["countries"] = countries; d["oneSided"] = one; d["proofs"] = self~pairs(proofs); d["links"] = self~pairs(links); d["document"] = doc; d["rulesHere"] = rules; d["rulesFrom"] = .nil; if said~hasIndex(source) then d["rulesFrom"] = said[source]; d["why"] = why; all~append(d)
  end
  notes = self~lines(data"/origin_notes.tsv"); s = .Stream~new(data"/list.txt"); x = s~open("read"); parse value s~lineIn with " as it is on " day .; s~close; day = day~strip("T", ";")
/* the product rules of one scheme, read when they are first asked for: .Array of sets, headings */
::method book private
  expose kept folder
  use strict arg k
  if kept~hasIndex(k) then return kept[k]
  sets = .StringTable~new; heads = .StringTable~new; texts = .StringTable~new
  do z over self~lines(folder || k".tsv"); parse var z kind "09"x n "09"x rest; select case kind; when "T" then texts[n] = rest; when "S" then sets[n] = rest; otherwise heads[n] = rest; end; end
  kept[k] = .Array~of(sets, heads, texts); return kept[k]
::method lines private
  use strict arg f
  s = .Stream~new(f); if s~open("read") \== "READY:" then raise syntax 93.900 array("cannot read" f); a = s~makeArray; s~close; a~delete(1); return a
::method pairs private
  use strict arg t
  out = .Array~new; do z over t~makeArray("|"); if z == "" then iterate; q = z~lastPos("@"); d = .Directory~new; d["says"] = z~left(q - 1); d["at"] = z~substr(q + 1); out~append(d); end; return out
/* the schemes of a place for a country */
::method schemes
  expose all
  use strict arg place, country
  out = .Array~new; do d over all; if d["place"] == place & wordPos(country, d["countries"]) > 0 then out~append(d); end; return out
/* how many lines with a lower rate the tariff list has for a country that has no scheme here; 0 when there are none */
::method linesWithout
  expose gaps
  use strict arg place, country
  if gaps~hasIndex(place"/"country) then return gaps[place"/"country]; return 0
/* .nil when the product rules of the scheme are not here; else an array of sets: range, part, rules, ended; a rule has says, until, notes. One of rules is enough; what stands under
   ended held until the day it names, which is before the day of the list. */
::method rules
  expose day
  use strict arg scheme, code
  k = scheme["rulesHere"]; if k == "" then return .nil
  out = .Array~new; b = self~book(k); sets = b[1]; texts = b[3]; c = code~left(6, "0"); if \b[2]~hasIndex(c~left(4)) then return out
  parse value b[2][c~left(4)] with . "09"x n_ "09"x others; p = (";"others)~pos(";"c"="); if p > 0 then parse value (";"others)~substr(p + 8) with n_ ";" .
  do n over n_~makeArray(" ")
    if n == "" then iterate
    parse value sets[n] with range "09"x part "09"x rest; d = .Directory~new; d["range"] = range; d["part"] = part; d["rules"] = .Array~new; d["ended"] = .Array~new
    do z over rest~makeArray("|"); parse var z until "@" n_ "+" more; r = .Directory~new; r["until"] = until; r["says"] = texts[n_]; r["notes"] = .Array~new; do q over more~makeArray("+"); if q \== "" then r["notes"]~append(texts[q]); end; if until \== "" & until << day then d["ended"]~append(r); else d["rules"]~append(r); end; out~append(d)
  end
  return out
/* what else has been decided about these goods under this scheme: directories says, at, from */
::method notes
  expose notes
  use strict arg scheme, code
  out = .Array~new
  do z over notes; parse var z k "09"x heads "09"x from "09"x says "09"x at; if (k \== scheme["rulesHere"] & k \== scheme["place"]"/"scheme["scheme"]) | (heads \== "*" & wordPos(code~left(4), heads) = 0) then iterate; d = .Directory~new; d["says"] = says; d["at"] = at; d["from"] = from; out~append(d); end
  return out
::requires "TariffBook.cls"
