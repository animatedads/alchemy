/* print.rex TARGETFILE BOOK MD|HTML [PICTURES] - the pages on the output.  Claude (Opus 5.6) */
parse arg tf bf form pics .; d = .RsTargets~read(tf)
if d["target"] == "cage" then s = .RsCageSpeech; else s = .RsWebSpeech
p = .RsPrint~new(.RsBook~load(bf), s~new(d["name"], d["call"]), pics); if form~upper == "HTML" then say p~html; else say p~markdown
::requires "RsTargets.cls"
::requires "RsPrint.cls"
::requires "RsSpeech.cls"
