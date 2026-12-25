/* approve.rex - the person's side: what waits to be sent, and yes or no.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026.
   rexx approve.rex SPOOL            shows what waits
   rexx approve.rex SPOOL yes ID
   rexx approve.rex SPOOL no ID                                           */
parse arg spool answer id .
side = .WorkerSide~forSpool(spool)
found = 0
do w over .BrowserFiles~folders(spool)
  side~enter(side~numberOf(w))
  do name over .BrowserFiles~list(spool || "/" || w || "/pending", ".json")
    p = .JsonText~read(.BrowserFiles~read(spool || "/" || w || "/pending/" || name))
    if answer \== "" then do
      if p["id"] \== id then iterate
      if wordpos(answer, "yes no") = 0 then do
        side~leave
        leave w
      end
      .BrowserFiles~write(spool || "/" || w || "/decided/" || id, answer)
      side~leave
      say answer || ":" id
      exit 0
    end
    found = found + 1
    say p["id"] " for" w " until" p["expires"]
    say "  " p["what"] "to" p["to"]
    say "  " p["address"]
    do f over p["fields"]
      say "     " f["name"] "=" f["value"]
    end
  end
  side~leave
end
if answer \== "" then do
  say "nothing waits under" id
  exit 1
end
if found = 0 then say "nothing waits"
exit 0
::requires "WorkerSide.cls"
::requires "BrowserFiles.cls"
::requires "JsonText.cls"
