/* TariffOrigin.cls -- which scheme of preference a country has with the UK or the EU, what proof it takes, and where they are here, the product rules.
 *  o = .TariffOrigin~new;  s = o~schemes("UK", "FR");  r = o~rules(s[1], "870380")
 *  It says what a rule is, never whether goods meet it. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
::class TariffOrigin public
::constant module_version "0.1-dev5"
::constant module_lastChanged "2027-01-01"
::method init
  expose all sets codes notes day
  use strict arg data = (.TariffBook~data)
  all = .Array~new; sets = .StringTable~new; codes = .StringTable~new; tab = "09"x
  do z over self~lines(data"/origin.tsv")~~appendAll(self~lines(data"/au/origin.tsv"))
    parse var z place (tab) k (tab) title (tab) countries (tab) one (tab) proofs (tab) links (tab) doc (tab) rules
    d = .Directory~new; d["place"] = place; d["scheme"] = k; d["title"] = title; d["countries"] = countries; d["oneSided"] = one; d["proofs"] = self~pairs(proofs); d["links"] = self~pairs(links); d["document"] = doc; d["rulesHere"] = rules; all~append(d)
  end
  notes = self~lines(data"/origin_notes.tsv"); s = .Stream~new(data"/list.txt"); x = s~open("read"); parse value s~lineIn with " as it is on " day .; s~close; day = day~strip("T", ";")
  do z over self~lines(data"/origin_sets.tsv"); parse var z n (tab) rest; sets[n] = rest; end
  do z over self~lines(data"/origin_codes.tsv"); parse var z k (tab) c (tab) how (tab) n; codes[k c] = how n; end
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
/* .nil when the product rules of the scheme are not here; else an array of sets: range, part, rules, ended. One of rules is enough; what stands under
   ended held until the day it names, which is before the day of the list. */
::method rules
  expose sets codes day
  use strict arg scheme, code
  k = scheme["rulesHere"]; if k == "" then return .nil
  out = .Array~new; c = k code~left(6, "0"); if \codes~hasIndex(c) then return out
  do n over codes[c]~subWord(2)~makeArray(" ")
    parse value sets[n] with range "09"x part "09"x rest; d = .Directory~new; d["range"] = range; d["part"] = part; d["rules"] = .Array~new; d["ended"] = .Array~new
    do z over rest~makeArray("|"); parse var z until "@" says; r = .Directory~new; r["until"] = until; r["says"] = says; if until \== "" & until << day then d["ended"]~append(r); else d["rules"]~append(r); end; out~append(d)
  end
  return out
/* what else has been decided about these goods under this scheme: directories says, at, from */
::method notes
  expose notes
  use strict arg scheme, code
  out = .Array~new
  do z over notes; parse var z k "09"x heads "09"x from "09"x says "09"x at; if k \== scheme["rulesHere"] | wordPos(code~left(4), heads) = 0 then iterate; d = .Directory~new; d["says"] = says; d["at"] = at; d["from"] = from; out~append(d); end
  return out
::method wasAsked
  expose codes
  use strict arg scheme, code
  c = scheme["rulesHere"] code~left(6, "0"); return codes~hasIndex(c) & codes[c]~left(1) == "="
::requires "TariffBook.cls"
