/* OrphanReport.cls - the findings as text, and the progress lines.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027. */
::class OrphanReport public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::method lines class
  use strict arg survey,name,found
  out=.array~new; map=survey~map; m=map~measure
  out~append(name":" m[2] "of" m[1] "statements ran, in" map~runs "run"copies("s",map~runs\=1)"." found~items "finding"copies("s",found~items\=1)".")
  n=0
  do o over map~outcomes
    n=n+1
    if o~code\=="RETURNED" then out~append("  Run" n "did not end by itself:" o~text)
  end
  do f over found
    out~append("")
    what=f~routine~name
    if f~whole then out~append(f~number". " f~code " "what " "f~place)
    else out~append(f~number". " f~code " "f~place" in" what)
    out~append("    "f~why)
    if f~note\=="" & \f~whole then out~append("    | "f~note)
    if f~trial\==.nil then do
      t=f~trial; line="    bench:" t~code" - "t~text
      if t~how\=="" then line=line "("t~how")"
      if t~fresh>0 then line=line"; new statements run:" t~fresh
      out~append(line)
    end
  end
  return out

/* Progress goes through the estate's oorexx_logging where ALCHEMY_REPO_ROOT leads to it, and is plain lines where not. */
::class OrphanLog public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2027-01-02"
::attribute framework get
::method init
  expose sink name stream framework
  use strict arg name,stream
  sink=.nil; framework=""
  root=value("ALCHEMY_REPO_ROOT",,"ENVIRONMENT")
  if root=="" then return
  place=root"/packages/oorexx_logging_stream_target_v0.1/src/LogStreamTarget.cls"
  if \SysIsFile(place) then return
  signal on syntax name plain
  pkg=.context~package~loadPackage(place)
  sink=pkg~findClass("ToolProgress")~new(name,self,"LINE",pkg~findClass("Log")~INFO,stream)~logger
  info=pkg~findClass("Log")~INFO; framework=place
  self~info=info
  return
  plain:
  sink=.nil; framework=""
::attribute info private
::method line
  expose sink name stream
  use strict arg text
  if sink==.nil then do; stream~say(time() name":" text); return; end
  sink~log(self~info,text)
