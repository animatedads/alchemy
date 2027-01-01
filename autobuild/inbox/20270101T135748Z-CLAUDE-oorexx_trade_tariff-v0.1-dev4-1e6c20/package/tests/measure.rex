/* measure.rex -- rexx tests/measure.rex UK|EU|US GOODS [all]: for each of the goods, at which place the right heading stands.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. */
parse arg place goods all; book = .TariffBook~ofPlace(place); n = 0; one = 0; three = 0; five = 0; call time "R"
do z over .Stream~new(goods)~makeArray
  if z~left(1) == "#" then iterate
  parse var z ask "|" want; n = n + 1; r = book~find(ask, 5); at = 0
  do i = 1 to r~items; if want~wordPos(r[i]["code"]) > 0 then do; at = i; leave; end; end
  if at = 1 then one = one + 1; if at > 0 & at <= 3 then three = three + 1; if at > 0 then five = five + 1
  if at \= 1 | all \== "" then do; l = ""; do x over r; l = l x["code"] || "(" || x["score"]~format(, 2) || ")"; end; h = ""; if r~items > 0 then h = r[1]["how"] r[1]["words"][1]; say left(at, 2) left(ask, 36) "want" want "|" l "|" h; end
end
say "GOODS" n "first" one "in three" three "in five" five "seconds" time("E")
::requires "TariffBook.cls"
