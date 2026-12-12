/* Measure repeated queries to a resident, already-loaded graph.
 * Usage: rexx examples/resident_benchmark.rex MANIFEST SELECTOR
 * Trusted local manifest only. Not a production endpoint. */
parse arg manifest selector
if manifest=="" | selector=="" then exit 2
g=.CaGraph~new
do line over .stream~new(manifest)~arrayIn
  if line~strip=="" | line~left(1)=="#" then iterate
  if g~attach(.CaShard~load(line))\=="OK" then exit 2
end
call time "R"
facts=0
do 100
  resultPacket=g~impact(selector,12,2)
  if resultPacket~STATUS\=="REVIEW_REQUIRED" then exit 2
  facts+=resultPacket~TOTAL
end
say "resident_queries=100"
say "candidate_rows_counted="||facts
say "elapsed_seconds="||time("E")
exit 0
::requires "CodeAssist.cls"
