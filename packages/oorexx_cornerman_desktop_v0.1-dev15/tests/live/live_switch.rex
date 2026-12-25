/* live_switch.rex -- MC01-MC08 (REQ-00015191): the REAL Claude Code with a stand-in for the model that refuses on Opus 5.5 as its
 * maker's safeguards do. With "its own default" another model answers, and that is said; with a chosen model none does.
 * No model is asked and nothing is paid. sh live_switch.sh HOMEDIR CLAUDE-FOLDER
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
.local~bad = 0; .local~n = 0
parse arg log
do model over .array~of("", "claude-opus-5-5")
  call SysFileDelete log
  h = .Heard~new; r = .DeskAgents~new~askIn("hello", "", value("HOME", , "ENVIRONMENT"), "", "claude-code", h, .DeskReach~new, model)
  do 600 while h~over == 0; call SysSleep .1; end
  t = h~steps~makeString("L", " | "); asked = .array~new; s = .stream~new(log)
  do l over s~arrayIn; parse var l '"model": "' m '"'; asked~append(m); end; s~close
  say "    " t; say "    asked:" asked~makeString("L", " ")
  if model == "" then do
    call ok "MC01 the change is said", t~pos("Opus 5 answers instead") > 0 & r~switched, t
    call ok "MC01 and it stands beside the answer", r~swapWords~pos("Opus 5 wrote this answer") = 1, r~swapWords
    call ok "MC03 the other model did answer", asked~hasItem("claude-opus-5") & r~answerText~pos("stand-in answer") > 0, r~answerText
    call ok "MC04 the cost of each", (t~pos(" Opus 5.5") > 0 | t~pos(" Opus 5.6") > 0) & t~pos("Cost $") > 0 & r~costs~items = 2, r~costWords
  end
  else do
    call ok "MC02 no other model was asked", \asked~hasItem("claude-opus-5") & \r~switched & r~state == "FAILED", r~state
    call ok "MC05 MC07 what it cost, and what the person can do", r~stoppedByMaker~pos("part that ran cost $") > 0 & r~stoppedByMaker~pos("another model below") > 0, r~stoppedByMaker
  end
end
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::class Heard
::attribute steps
::attribute over
::method init; self~steps = .array~new; self~over = 0
::method agentLine unguarded; use arg run, text; self~steps~append(text)
::method agentEnded unguarded; use arg run; self~over = 1
::requires "DeskAgents.cls"
