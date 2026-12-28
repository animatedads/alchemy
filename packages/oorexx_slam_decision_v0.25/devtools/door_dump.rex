/* door_dump.rex FIXTURES OUT -- sends the fixture rows through the door and writes every answer as a line of JSON,
 * so that two versions can be compared answer by answer.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
 * Run it once with each version: rexx devtools/door_dump.rex tests/fixtures /tmp/new.jsonl
 */
parse arg dir out .
here = filespec("location", .context~package~name); b = .SlamDecisionBroker~new(here || "../home_concepts.src"); js = .json~new; call SysFileDelete out; o = .stream~new(out); o~open("write replace"); total = 0
do f over .array~of("home_dev", "home_test88", "home/reworded_set1", "home/harder_set1_test", "home/harder_set1_dev", "python/cruxeval_dev_rows", "chess/chessbench_dev100", "cladder_dev1000", "tools/set_1_questions", "tools/set_2_questions", "tools/set_3_questions", "eng/P_dev_questions", "eng/E_dev_questions", "eng/M_dev_questions", "shell/B_questions", "shell/D_questions", "shell/S_questions", "shell/gemini_2026-12-22", "dates/calendar_keys", "dates/dtg_keys", "repair/json_dev", "repair/xml_dev", "repair/edi_dev", "repair/jcl_dev", "repair/code_dev", "repair/jes_keys")
  s = .stream~new(dir || "/" || f || ".jsonl"); s~open("read"); n = 0
  do line over s~arrayIn
    if line~strip == "" then iterate
    row = js~fromJson(.JsonText~utf8(line)); a = .directory~new; n = n + 1
    select
      when f~left(7) == "repair/" then do; op = "SLAMREPAIR.FIX"; a["text"] = row["in"]; k = f~substr(8)~changeStr("_dev", "")~changeStr("jes_keys", "jcl"); if k == "code" then if row~hasIndex("lang") then if row["lang"]~string \== "" then k = row["lang"]; a["format"] = k; end
      when f~left(6) == "dates/" then do; op = "SLAMCLARIFY.ALL"; a["text"] = row["question"]; if row~hasIndex("responses") then if row["responses"]~isA(.Directory) then a["responses"] = row["responses"]; end
      when row~hasIndex("state") then do; op = "SLAMDECISION.DECIDE"; a["state"] = row["state"]; a["questions"] = row["questions"]; end
      otherwise do
        op = "SLAMDECISION.DECIDE"; st = .directory~new; do k over .array~of("context", "request", "question"); if row~hasIndex(k) then st[k] = row[k]; end
        q = .directory~new; q["instructions"] = row["question"]; c = .directory~new; ops = row["options"]
        if ops~isA(.Array) then do i = 1 to ops~items; c["o" || i~right(3, 0)] = ops[i]; end; else c = ops
        q["criteria"] = c; qs = .directory~new; qs["q"] = q; a["state"] = st; a["questions"] = qs
      end
    end
    r = b~dispatch(op, a, "p"); v = r~value; if v~isA(.Directory) then text = js~toJson(v)~changeStr("0a"x, " ")~changeStr("0d"x, ""); else text = '{"failure":"' || r~code || '"}'
    o~lineout(f || "#" || n || "09"x || text)
  end
  s~close; total = total + n; say f n
end
o~close; say "calls" total
::requires "SlamDecisionMcp.cls"
