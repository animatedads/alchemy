/* test_numbers.rex -- how a number is written, and which Jackson.
 *  1. tests/fixtures/numbers/number_keys.txt: values worked out by Python.
 *  2. sentences: text | terms asked, "-" for none | what must be settled, or
 *     why=... for a conflict.
 *  Architecture: Tom Dyer. Code and cases: Claude (Opus 5.6), 2026-12-22.
 */
here = filespec("location", .context~package~name)
fails = 0; n = 0; g = .NumberReader~new
s = .stream~new(here || "fixtures/numbers/number_keys.txt"); s~open("read"); keys = 0
do while s~lines > 0
  line = s~linein; if line~left(1) == "#" | line == "" then iterate
  parse var line written "|" want
  d = g~clarify("The total was" written || ".")
  got = written; if d["numbers"]~items = 1 then got = d["numbers"][1]["value"]
  keys = keys + 1
  if got \== want | d["hang_on"] \== "" then do; fails = fails + 1; if fails < 15 then say "FAIL" written "read as" got "want" want "|" d["hang_on"]; end
end
s~close
if keys < 1500 then do; fails = fails + 1; say "FAIL only" keys "keys read"; end
eur = "E282AC"x; gbp = "C2A3"x; q = "E28099"x
do c over .array~of( -
  "Send 1.234 widgets to the Berlin office.|number style|", "Send 1.234 widgets.|-|", "Send 1,234 widgets to Paris.|number style|", "Send 1,234 widgets to Leeds.|-|", -
  "The bill is" eur || "1.234.|-|1.234 = 1234", "The bill is 1.234" eur || ".|-|1.234 = 1234", "Diesel is" eur || "1.459 per litre.|-|1.459 = 1.459", "Diesel is" eur || "1,459/litre.|-|1,459 = 1.459", -
  "The bill is" gbp || "1,234.|-|", "In Germany it is 1.234,56 for 1.234 units.|-|", "In Germany it is 3,50 for 1.234 kg.|-|", "In Germany it is 3.50 for 1.234 kg.|-|", -
  "1.234 people came in Paris.|-|people come whole", "Randy" || q || "s rule is 10,000 hours.|-|", "Ping 192.168.100.200 from version 1.234 on 28.12.2026.|-|", -
  "The German debt is 3 billion.|billion|", "The debt is 3 billion.|-|", "In 1950 the British debt was 26 billion.|billion|", "In 2020 the British debt was 2 trillion.|-|", "It cost" eur || "3 billion.|-|", -
  "It made $5M and spent $2MM.|-|M = thousand", "It made $5M.|-|", "Unemployment rose by 2%.|percent change|", "The rate rose by 2 percentage points.|-|", "The rate fell by 2 per cent.|percent change|", -
  "The rate rose to 7%.|-|", "The rate rose from 5% to 7%, up 2%.|-|change = points", "The rate rose from 5% to 7%, up 40%.|-|change = relative", "The rate rose from 5% to 7%, up 3%.|-|why=not a change of 3%", -
  "The price rose by 2%.|-|", "His heart rate rose by 10%.|-|", "Market share fell by 3%.|percent change|", "The share price fell by 3%.|-|", "Inflation has caused the price of nails to increase by 10%.|-|", -
  "Pick a number between 1 and 10.|between|", "Pick a number between 1 and 10 inclusive.|-|", "It is between 1 and 10 miles.|-|", "Pick a real number between 0 and 1.|-|", -
  "Tom is three times older than Ann.|times more|", "Tom has 3 times as many as Ann.|-|", "He went 3 times more.|-|", "It is 3 times cheaper than that.|-|", -
  "The limit is 100 mb.|mb|", "The limit is 100 MB.|-|", "Email a 20 mb file.|-|mb = bytes", "A 100 mb connection.|-|mb = bits", "The pressure is 1013 mb.|-|mb = millibars", "The plant uses 5 MBtu.|mbtu|", "The plant uses 5 MMBtu.|-|", -
  "Buy 1, 2 and 3.|-|", "Call 020 7946 0000 at 10:30.|-|")
  parse var c text "|" want "|" settled
  d = g~clarify(text); got = asked(d); n = n + 1
  held = d["clarified"]~pos(settled) > 0
  if settled~left(4) == "why=" then held = d["hang_on"] == "CONFLICT" & d["why"]~pos(settled~substr(5)) > 0
  else if d["hang_on"] == "CONFLICT" then held = .false
  if settled == "" then held = d["hang_on"] \== "CONFLICT"
  if got \== want | \held then do; fails = fails + 1; say "FAIL asked" got "want" want "|" d["hang_on"] d["clarified"] d["why"] "|" text; end
end
/* responses, and the plain text handed to the reader that computes */
do c over .array~of("Send 1.234 widgets to Berlin.|number style=decimal_comma|Send 1234 widgets to Berlin.", "Send 1.234 widgets to Berlin.|number style=decimal_point|Send 1.234 widgets to Berlin.", -
  "Send 1,5 kg to Berlin for" eur || "2,50.|=|Send 1.5 kg to Berlin for" eur || "2.50.", "Tom is three times older than Ann.|times more=n_times|Tom is 3 times as old as Ann.", "Tom has 3 times more nails than Ann.|times more=n_plus_1|Tom has 4 times as many nails as Ann.")
  parse var c text "|" term "=" val "|" want
  r = .directory~new; if term \== "" then r[term] = val
  d = g~clarify(text, r); n = n + 1
  if d["plain"] \== want | d["hang_on"] \== "" then do; fails = fails + 1; say "FAIL plain [" || d["plain"] || "] want [" || want || "]" d["hang_on"]; end
end
/* names: the first two cases are Tom Dyer's */
w = .NameReader~new
do c over .array~of( -
  "Black Jackson and white Jackson work here. Send it to Jackson.|jackson", "Old Sal met young Sal. Sal smiled.|sal", "Old Sal met young Sal. Old Sal smiled.|-", "Old Sal met Barnaby. Sal smiled.|-", -
  "Hungry Barnaby ate. Happy Barnaby slept. Barnaby woke.|-", "Tom Jackson and Mary Jackson work here. Ask Jackson.|jackson", "Tom Jackson called. Jackson was cross. Then Mary Jackson came.|-", -
  "Tom Smith and Tom Jones are here. Tom will speak.|tom", "Tom Smith is here. Tom will speak.|-", "Mr Jackson and Mrs Jackson came. Jackson paid.|jackson", "Mr Jackson and Tom Jackson came. Jackson paid.|-", -
  "Google Drive and Google Docs are down. Restart Google.|-", "The White House and the Black House are houses.|-", "Tell Jackson that old Jackson and young Jackson are here.|jackson", "Tom Jackson and Mary Jackson came. Jackson" || q || "s car broke.|jackson")
  parse var c text "|" want
  d = w~clarify(text); got = asked(d); n = n + 1
  if got \== want then do; fails = fails + 1; say "FAIL name asked" got "want" want "|" text; end
end
r = .directory~new; r["jackson"] = "white_jackson"
d = w~clarify("Black Jackson and white Jackson work here. Send it to Jackson.", r)
n = n + 1; if d["hang_on"] \== "" | d["clarified"] \== "jackson = white_jackson;" then do; fails = fails + 1; say "FAIL the answer was not taken:" d["clarified"]; end
if fails = 0 then say "PASS test_numbers:" keys "values worked out by Python," n "sentences"; else say "FAIL test_numbers:" fails
exit (fails > 0)

asked: procedure
  use arg d
  s = ""
  do x over d["clarify"]
    s = s || "," || x["term"]
    if x["choices"]~items < 2 then s = s || "(choices missing)"
  end
  s = s~strip("L", ","); if s == "" then s = "-"
  return s
::requires "NumberReader.cls"
::requires "NameReader.cls"
