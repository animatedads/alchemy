/* test_gsm_relate.rex -- relations between named things, in minimal pairs:
 *  each pair differs by the one word that must change the calculation.
 *  Architecture: Tom Dyer. Code and cases: Claude (Fable 5.2), 2026-12-22.
 */
fails = 0; n = 0
g = .GsmTyped~new
cases = .array~of( -
  "Jar A has 28 marbles. Jar B has 12 more marbles than jar A. Jar C has twice as many marbles as jar B. How many marbles are there altogether?|148", -
  "Jar A has 28 marbles. Jar B has 12 fewer marbles than jar A. Jar C has twice as many marbles as jar B. How many marbles are there altogether?|76", -
  "Jar A has 28 marbles. Jar B has 12 more marbles than jar A. Jar C has twice as many marbles as jar A. How many marbles are there altogether?|124", -
  "Stan weighs 5 more kilograms than Steve. Steve is eight kilograms lighter than Jim. If Jim weighs 110 kilograms and the three of them crowd onto a scale at the same time, what is their total weight?|319", -
  "Governor Sandoval gave twice as many addresses as Governor Hawkins. Governor Sloan gave ten more addresses than Governor Sandoval. If Governor Sandoval gave 12 addresses, how many addresses did the three of them give altogether?|40", -
  "Bucket A has 4 more apples than bucket B while bucket B has 3 more apples than bucket C. If bucket C has 9 apples, how many apples are in all 3 buckets?|37", -
  "Ana is two metres taller than Ben. If Ben is 5 metres tall, calculate their combined height.|12", -
  "Ana is two metres shorter than Ben. If Ben is 5 metres tall, calculate their combined height.|8", -
  "Ana has 6 more pens than Ben. Ben has 10 pens. How many pens does Ana have?|16", -
  "A shop has twice as many stone beads as crystal beads. It has 20 crystal beads. How many stone beads does it have?|40", -
  "A shop has half as many stone beads as crystal beads. It has 20 crystal beads. How many stone beads does it have?|10", -
  "A shop has twice as many stone beads as crystal beads. It has 20 crystal beads. How many beads does it have in total?|60", -
  "A farm has three fewer than twice as many cows as pigs. There are 10 pigs. How many cows are there?|17", -
  "A farm has three more than twice as many cows as pigs. There are 10 pigs. How many cows are there?|23", -
  "A zoo has 3 times as many pythons as boas. There are 12 pythons. How many boas are there?|4", -
  "On Tuesday Sam sees half as many birds as he did on Monday. On Monday he saw 30 birds. How many birds did he see in total?|45", -
  "Kara read half the number of books that Amanda read. Amanda read 18 books. How many books did Kara read?|9", -
  "William and Harry played 15 rounds. William won 5 more rounds than Harry. How many rounds did William win?|10", -
  "William and Harry played 15 rounds. William won 5 fewer rounds than Harry. How many rounds did William win?|5", -
  "Justin and Sabrina have 50 pencils combined. Justin has 8 more than twice as many pencils as Sabrina. How many pencils does Sabrina have?|14", -
  "A dog has 3 less lives than a cat. A cat has 9 lives. How many lives does a dog have?|6", -
  "Bill has 6 times as many nuts as Harry. Harry has twice as many nuts as Sue. If Sue has 48 nuts, how many nuts do Bill and Harry have combined?|672", -
  "Bill has 6 times as many nuts as Harry. Harry has twice as many nuts as Sue. If Sue has 48 nuts, how many nuts do they have altogether?|720", -
  "Mark has 50% more points than Eric. Eric has 6 points. How many points does Mark have?|9")
do c over cases
  parse var c q "|" want
  d = g~decide(q, .array~of(want, want + 7, want * 2 + 1, want + 100))
  n = n + 1
  if d["pick"] \= 1 | d["tier"] \== "R" then do; fails = fails + 1; say "FAIL" want "got pick" d["pick"] "tier" d["tier"] "|" d["why"] "|" q; end
end
/* the running balance, in minimal pairs: "of his money" against "of his remaining money" */
led = .array~of( -
  "Josh had 100 candies. He gave his 3 siblings 10 candies each. Then he gave half of the remaining candies to his best friend. He ate 16 candies. How many candies are left?|19", -
  "Randy has 30 dollars. He spent 10 dollars on lunch. He spent a quarter of the money he had left on an ice cream. How many dollars does Randy have left?|15", -
  "Randy has 30 dollars. He spent 10 dollars on lunch. He spent a quarter of his money on an ice cream. How many dollars does Randy have left?|12.5", -
  "Mia had 40 stickers. She lost 4 stickers and then found 10 stickers. How many stickers does she have left?|46", -
  "Mia had 40 stickers. She gave 25% of the remaining stickers to Tom. How many stickers are left?|30")
do c over led
  parse var c q "|" want
  qr = .directory~new; qr["quarter"] = "fourth"      /* the quarter is asked about unless stated */
  d = g~decide(q, .array~of(want, want + 7, want * 2 + 1, want + 100), qr)
  n = n + 1
  if d["pick"] \= 1 | d["tier"] \== "L" then do; fails = fails + 1; say "FAIL" want "got pick" d["pick"] "tier" d["tier"] "|" d["why"] "|" q; end
end
/* a statement it does not understand: the relations reader stands aside */
r = .GsmRelate~new~solve(.GsmReader~new~sentences("Ana has 6 more pens than Ben. Ben bought 10 pens and lost 3. How many pens does Ana have?"))
n = n + 1
if r \== .nil then do; fails = fails + 1; say "FAIL answered a problem with a statement it does not read"; end
/* the problem's own rate is believed over the table */
r = .directory~new; r["gallon"] = "us_liquid"; r["cup"] = "us_customary"
d = g~decide("Mr. Williams bought 10 gallons of juice for a party. Each gallon has 10 cups. At the party, 5 cups of juice were left. How many cups of juice were drunk?", .array~of("95", "155", "175", "15"), r)
n = n + 1
if d["pick"] \= 1 then do; fails = fails + 1; say "FAIL own rate: pick" d["pick"] d["why"] d["quantities"]; end
if fails = 0 then say "PASS test_gsm_relate:" n "checks"
else say "FAIL test_gsm_relate:" fails "of" n
exit (fails > 0)
::requires "GsmTyped.cls"
