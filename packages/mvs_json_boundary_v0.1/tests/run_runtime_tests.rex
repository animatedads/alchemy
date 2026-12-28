/* Equivalence: same operation JSON vs XML, same canonical result.
   Architecture: Tom Dyer. Code: Muse. */
checks=0; failures=0

/* XML codec */
doc=.XmlCodec~parse('<envelope><service>mq</service><operation>put</operation><params><queue>ORDERS</queue><message>a &lt;b&gt; &amp; "c"</message></params></envelope>')
env=doc~get("envelope")
call check env~get("params")~get("message")='a <b> & "c"', "XML escaping unescaped"
xml=.XmlCodec~write("envelope",env)
call check xml~pos("&lt;b&gt; &amp;")>0, "XML escaping re-escaped"
call check .Ebcdic~toEbcdic("<","CP037")=="4C"x, "angle < CP037 4C"
call check .Ebcdic~toEbcdic("<","CP1047")=="4C"x, "angle < CP1047 4C same"
call check .Ebcdic~toEbcdic(">","CP037")=="6E"x, "angle > CP037 6E"
call check .Ebcdic~toEbcdic(">","CP1047")=="6E"x, "angle > CP1047 6E same - XML survives both, JSON brackets do not"
call expectError "mismatched XML refused", '.XmlCodec~parse("<a></b>")'
call expectError "unterminated XML refused", '.XmlCodec~parse("<a>")'

/* Equivalence across every service, fresh registry each side */
ops=.array~of( -
  "mq","put",'{"queue":"ORDERS","message":"hello <world> & all"}', -
  "mq","depth",'{"queue":"ORDERS"}', -
  "db2","exec",'{"sql":"INSERT INTO ORDERS VALUES (1)"}', -
  "cics","link",'{"program":"ORD01","commarea":"abc"}', -
  "kicks","link",'{"program":"ORD01","commarea":"abc"}', -
  "file","write",'{"name":"ORDERS.FILE","record":"REC1"}', -
  "job","submit",'{"jcl":"//JOB1 JOB"}')
do i=1 to ops~items by 3
  service=ops[i]; operation=ops[i+1]; params=ops[i+2]
  jsonEnv='{"correlationId":"eq-1","service":"'service'","operation":"'operation'","params":'params'}'
  rj=.MvsServices~new~registerAll(.ServiceRegistry~new)~handle(jsonEnv,"application/json","application/json")
  /* XML envelope built from same canonical params */
  envObj=.JsonParser~parse(jsonEnv)
  xmlEnv=.XmlCodec~write("envelope",envObj)
  rx=.MvsServices~new~registerAll(.ServiceRegistry~new)~handle(xmlEnv,"application/xml","application/xml")
  canonJ=.JsonWriter~write(.JsonParser~parse(rj["body"]))
  docX=.XmlCodec~parse(rx["body"]); canonX=.JsonWriter~write(docX~get("response"))
  call check canonJ=canonX, "equivalence" service"/"operation canonJ "vs" canonX
  call check canonJ~pos('"correlationId":"eq-1"')>0, "correlation preserved" service
  call check canonJ~pos('"status":"OK"')>0, "status OK" service"/"operation
end

/* Cross-format: JSON in, XML out and vice versa */
reg=.MvsServices~new~registerAll(.ServiceRegistry~new)
r=reg~handle('{"correlationId":"x1","service":"mq","operation":"depth","params":{"queue":"Q"}}',"application/json","application/xml")
call check r["contentType"]="application/xml" & r["body"]~pos("<correlationId>x1</correlationId>")>0, "negotiation JSON in XML out"
r=reg~handle('<envelope><correlationId>x2</correlationId><service>mq</service><operation>depth</operation><params><queue>Q</queue></params></envelope>',"auto","application/json")
call check r["body"]~pos('"correlationId":"x2"')>0, "negotiation auto-detect XML, JSON out"
call expectError "bad Accept refused", 'reg~handle("{}","application/json","text/csv")'
call expectError "undetectable envelope refused", 'reg~handle("hello","auto","application/json")'

/* Same errors both formats */
ej=reg~handle('{"correlationId":"e1","service":"mq","operation":"get","params":{"queue":"EMPTY"}}',"application/json","application/json")
ex=reg~handle('<envelope><correlationId>e1</correlationId><service>mq</service><operation>get</operation><params><queue>EMPTY</queue></params></envelope>',"application/xml","application/xml")
call check ej["body"]~pos("RT-2033")>0 & ex["body"]~pos("RT-2033")>0, "same error code 2033 both formats"
call check reg~handle('{"service":"nope","operation":"x","params":{}}',"application/json","application/json")["body"]~pos("RT-002")>0, "unknown operation named"
call check reg~handle('{"service":"mq","operation":"put","params":{"queue":"Q"}}',"application/json","application/json")["body"]~pos("RT-003")>0, "missing param named"

/* Stateful sequence identical */
regJ=.MvsServices~new~registerAll(.ServiceRegistry~new)
regX=.MvsServices~new~registerAll(.ServiceRegistry~new)
regJ~handle('{"service":"mq","operation":"put","params":{"queue":"Q","message":"m1"}}',"application/json","application/json")
regX~handle('<envelope><service>mq</service><operation>put</operation><params><queue>Q</queue><message>m1</message></params></envelope>',"application/xml","application/xml")
gj=regJ~handle('{"correlationId":"s","service":"mq","operation":"get","params":{"queue":"Q"}}',"application/json","application/json")["body"]
gx=regX~handle('<envelope><correlationId>s</correlationId><service>mq</service><operation>get</operation><params><queue>Q</queue></params></envelope>',"application/xml","application/xml")["body"]
call check .JsonWriter~write(.JsonParser~parse(gj))=.JsonWriter~write(.XmlCodec~parse(gx)~get("response")), "stateful mq put/get equivalence"

/* Schema both ways */
call check reg~describeJson~pos('"service":"mq"')>0, "JSON schema describes mq"
call check reg~describeXsd~pos("<xs:element")>0 & reg~describeXsd~pos('name="queue"')>0, "XSD describes queue param"
call check reg~operations~items=10, "ten operations registered"

say checks "checks," failures "failures"
if failures>0 then exit 1
say "ALL PASS"; exit 0
check: procedure expose checks failures
  parse arg ok, label; checks+=1
  if \ok then do; failures+=1; say "FAIL:" label; end
  return
expectError: procedure expose checks failures
  parse arg label, code; checks+=1
  signal on syntax name caught
  interpret code
  failures+=1; say "FAIL (no error):" label; return
  caught: return
::requires "src/ServiceRuntime.cls"
