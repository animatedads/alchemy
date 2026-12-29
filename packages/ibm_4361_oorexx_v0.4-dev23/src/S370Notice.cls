/* S370Notice.cls - what whoever runs the machine must know, said once in a run, on the error stream, so that no result is disturbed.
   It goes through the Alchemy logging framework (oorexx_logging) when that is in REXX_PATH; without it the line comes all the same.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026. */
::class S370Notice public
::method activate class; expose said stream; said=.directory~new; stream=.nil
::method "stream=" class; expose stream; use arg stream                                                       /* another place for the lines; .nil: the error stream */
::method warn class                                                                                         /* 1 when it was said now, 0 when it had been said before */
  expose said stream; use arg text; if said[text]\==.nil then return 0; said[text]=1
  to=stream; if to==.nil then to=.error; if \self~logged(text,to) then to~lineout("WARN  ibm_4361:" text); return 1
::method logged class private
  use arg text,to; signal on any name NONE
  p=.package~new("LoggingCore.cls"); log=p~findClass("LOG"); service=p~findClass("LOGSERVICE")~new("ibm_4361"); target=.S370NoticeTarget~new(to); service~addTarget(target)
  service~addRule(p~findClass("LOGRULE")~new("ibm_4361-notice","ibm_4361",target~class~id,"WARN",log~INTERNAL,log~INTERNAL,log~INFO,.nil,.array~of("notice")))
  service~loggerFor(target,"WARN",.array~new,log~INTERNAL)~log(log~WARN,text); return target~written>0           /* a rule may have kept it back */
NONE: return .false
::class S370NoticeTarget
::attribute name get
::attribute written get
::method init; expose name to written; use arg to; name="notice"; written=0
::method accept; expose to written; use arg event; text=event~payload; if text==.nil then text=""; to~lineout(event~occurredAt event~levelName~left(5) event~component":" text~string); written=written+1; return .true
