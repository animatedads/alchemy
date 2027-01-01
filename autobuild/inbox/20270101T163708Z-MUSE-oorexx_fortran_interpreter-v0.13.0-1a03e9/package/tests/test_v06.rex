/* v0.6 regression: FtLibrary adapter to the Rexxmas connector.
   Architecture: Tom Dyer. Connector core: Luna / ChatGPT
   (oorexx_rexxmas_connector v0.1, vendored unmodified).
   Adapter and tests: Muse (Muse Spark 1.3).
   One contract, one journal, four languages: Fortran reaches a
   connector library through USE, exactly as through FtLibrary. */
fails = 0
/* INT function through the connector */
call exact "conn-add", "PROGRAM T|USE DEMO|WRITE(*,*) ADD32(20,22)|END", "42/"
/* BYTES_IN with lengthParam + BYTES_OUT exact, RETURN_ARG form */
call exact "conn-digest", "PROGRAM T|USE DEMO|CHARACTER*8 D|CALL DIGEST8('abc',3,D)|WRITE(*,*) D|END", "ba7816bf/"
/* INT_OUT copy-back */
call exact "conn-int-out", "PROGRAM T|USE DEMO|INTEGER N|CALL DOUBLE_IT(21,N)|WRITE(*,*) N|END", "42/"
/* CSTRING_IN: Fortran blank padding stripped at the boundary */
call exact "conn-cstring", "PROGRAM T|USE DEMO|CHARACTER*10 S|S='hi'|WRITE(*,*) SLEN(S)|END", "2/"
/* connector refusal (integer out of contract range) -> LIBRARY_FAULT */
call refuse "conn-range", "PROGRAM T|USE DEMO|WRITE(*,*) ADD8(100,100)|END", "LIBRARY_FAULT"
/* journal: one event per call, guestAbi fortran, replayable */
call journalCheck
/* recorded replay through the adapter, no live provider */
call replayCheck
if fails = 0 then say "PASS v06"
else say "FAIL v06" fails
exit fails
exact:
procedure expose fails
use arg name, body, want
src = body~changeStr("|", "0A"x)
e = .FtEngine~new
.FtConnectorLibrary~new(demoConnector(), "DEMO")~register(e)
r = e~run(src)
got = r["output"]~changeStr("0A"x, "/")
if r["outcome"] \= "RETURN" | got \= want then do
  fails = fails + 1
  say "FAIL" name r["outcome"] "["got"] want ["want"]" r["what"]
end
return
refuse:
procedure expose fails
use arg name, body, wantWhat
src = body~changeStr("|", "0A"x)
e = .FtEngine~new
.FtConnectorLibrary~new(demoConnector(), "DEMO")~register(e)
r = e~run(src)
if r["outcome"] \= "REFUSE" | r["what"]~abbrev(wantWhat) = 0 then do
  fails = fails + 1
  say "FAIL" name r["outcome"] r["what"] "want" wantWhat
end
return
journalCheck:
procedure expose fails
conn = demoConnector()
e = .FtEngine~new
.FtConnectorLibrary~new(conn, "DEMO")~register(e)
src = "PROGRAM T|USE DEMO|INTEGER N|CALL DOUBLE_IT(3,N)|WRITE(*,*) ADD32(N,1)|END"~changeStr("|", "0A"x)
r = e~run(src)
j = conn~journal
ok = r["outcome"] = "RETURN" & j~items = 2 & -
     j[1]["guestAbi"] = "fortran" & j[1]["status"] = "OK" & -
     j[1]["replayable"] = 1 & j[2]["function"] = "add32" & -
     j[2]["providerKind"] = "MODELLED"
if \ok then do
  fails = fails + 1
  say "FAIL journal" r["outcome"] j~items
end
return
replayCheck:
procedure expose fails
conn = demoConnector()
e = .FtEngine~new
.FtConnectorLibrary~new(conn, "DEMO")~register(e)
src = "PROGRAM T|USE DEMO|WRITE(*,*) ADD32(20,22)|END"~changeStr("|", "0A"x)
r1 = e~run(src)
replay = .LibraryConnector~new(demoContract(), -
  .RecordedProvider~new(conn~journal))
e2 = .FtEngine~new
.FtConnectorLibrary~new(replay, "DEMO")~register(e2)
r2 = e2~run(src)
e3 = .FtEngine~new
replay2 = .LibraryConnector~new(demoContract(), -
  .RecordedProvider~new(conn~journal))
.FtConnectorLibrary~new(replay2, "DEMO")~register(e3)
srcBad = "PROGRAM T|USE DEMO|WRITE(*,*) ADD32(1,1)|END"~changeStr("|", "0A"x)
r3 = e3~run(srcBad)
ok = r1["output"] = r2["output"] & r2["outcome"] = "RETURN" & -
     r3["outcome"] = "REFUSE"
if \ok then do
  fails = fails + 1
  say "FAIL replay" r1["outcome"] r2["outcome"] r3["outcome"] r3["what"]
end
return
opts:
procedure
d = .directory~new
do i = 1 to arg() by 2
  d[arg(i)] = arg(i + 1)
end
return d
demoContract:
procedure
c = .LibraryContract~new("demo", "0.1")
c~addFunction(.FunctionContract~new("add32", .array~of( -
  .ParamContract~new("a", "INT", opts("bits", 32, "signed", 1)), -
  .ParamContract~new("b", "INT", opts("bits", 32, "signed", 1))), -
  .ParamContract~new("return", "INT", opts("bits", 32, "signed", 1))))
c~addFunction(.FunctionContract~new("add8", .array~of( -
  .ParamContract~new("a", "INT", opts("bits", 8, "signed", 1)), -
  .ParamContract~new("b", "INT", opts("bits", 8, "signed", 1))), -
  .ParamContract~new("return", "INT", opts("bits", 8, "signed", 1))))
c~addFunction(.FunctionContract~new("digest8", .array~of( -
  .ParamContract~new("d", "BYTES_IN", opts("lengthParam", "n")), -
  .ParamContract~new("n", "INT", opts("bits", 64, "signed", 0)), -
  .ParamContract~new("md", "BYTES_OUT", opts("count", 8, "exact", 1))), -
  .ParamContract~new("return", "RETURN_ARG", opts("argument", "md"))))
c~addFunction(.FunctionContract~new("double_it", .array~of( -
  .ParamContract~new("a", "INT", opts("bits", 32, "signed", 1)), -
  .ParamContract~new("out", "INT_OUT", opts("bits", 32, "signed", 1))), -
  .ParamContract~new("return", "VOID")))
c~addFunction(.FunctionContract~new("slen", .array~of( -
  .ParamContract~new("s", "CSTRING_IN")), -
  .ParamContract~new("return", "INT", opts("bits", 32, "signed", 1))))
return c
demoConnector:
procedure
return .LibraryConnector~new(demoContract(), .DemoProvider~new)
::class DemoProvider public subclass LibraryProvider
::method init
  self~init:super("demo-modelled", "MODELLED", "canonical")
::method invoke
  use strict arg name, values
  select
    when name = "add32" | name = "add8" then -
      return .ConnectorResult~new(values["a"] + values["b"])
    when name = "digest8" then do
      h = .ConnectorHash~sha256(values["d"])
      d = .directory~new; d["md"] = h~left(8)
      return .ConnectorResult~new("md", d)
    end
    when name = "double_it" then do
      d = .directory~new; d["out"] = values["a"] * 2
      return .ConnectorResult~new("", d)
    end
    when name = "slen" then -
      return .ConnectorResult~new(values["s"]~length)
    otherwise raise syntax 93.900 additional ("unknown" name)
  end
::requires "FtEngine.cls"
::requires "FtLibrary.cls"
::requires "libraries/connector/RexxmasConnector.cls"
::requires "libraries/connector/FtConnectorAdapter.cls"
