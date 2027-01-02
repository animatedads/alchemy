/* apis.rex -- writes docs/KNOWN_APIS.md from the table of src/Plan42KnownApis.cls:  rexx bin/apis.rex > docs/KNOWN_APIS.md
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027. */
say "# The known APIs"
say ""
say "Written by bin/apis.rex from src/Plan42KnownApis.cls: change that, and not this file. Architecture: Tom Dyer. Written by: Claude (Opus 5.6), 1 January 2027."
say ""
say "An essay names one by its code: `The app uses the known API vat.invoice.` Each call can be charged. Rasen Falcon charges only an answer that decides something: no charge for no decision (Tom Dyer, 29 December 2026). No price stands here, because none is published."
say ""
say "## A language model"
say ""
say "`The app uses the known API llm from SUPPLIER with the model MODEL.` SUPPLIER is" .P42KnownApis~llms~toString("L", ", ") || ". It is charged by that supplier, on the key of who runs the app. The question, the words that the response may be, and what is decided on each are said in sentences 44 to 48 of THE_LANGUAGE.md."
call part "BUILT", "Rasen Falcon, built", "These addresses are written and passed Autobuild as Cornerman plugins. Whether one is switched on at cornerman.rasenfalcon.com has to be asked. The GET ones tell every field, with examples."
call part "PLANNED", "Planned", "Named in a plan or in the provider gateway (oorexx_cornerman_provider_gateway, ChatGPT). There is no address yet: an essay may name one, and it is then listed as not in the code."
call part "AGENT", "For an LLM, over MCP", "Cornerman tools that an agent uses. An app has no address for them."
exit 0
part:
  use arg state, title, lead
  say ""
  say "##" title
  say ""
  say lead
  say ""
  say "| Code | Call | What it answers |"
  say "|---|---|---|"
  do a over .P42KnownApis~all
    if a["state"] \== state then iterate
    call = a["method"] a["path"]~changestr("@NAME@", "NAME")
    say "|" a["code"] "|" call~strip "|" a["what"] "|"
  end
  return
::requires "../src/Plan42KnownApis.cls"
