/* print.rex TARGETFILE BOOK MD|HTML|LLM [PICTURES] - the pages on the output.  Claude (Opus 5.6) */
parse arg tf bf form pics .; d = .RsTargets~read(tf)
p = .RsPrint~new(.RsBook~load(bf), .RsTargets~speech(d), pics); select case form~upper; when "HTML" then say p~html; when "LLM" then say p~howto; otherwise say p~markdown; end
::requires "RsTargets.cls"
::requires "RsPrint.cls"
