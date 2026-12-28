/* Tests. Architecture: Tom Dyer. Code: Muse. */
checks=0; failures=0
call check .Ebcdic~toEbcdic("{","CP037")=="C0"x, "brace CP037 C0"
call check .Ebcdic~toEbcdic("{","CP1047")=="C0"x, "brace CP1047 C0 same"
call check .Ebcdic~toEbcdic("[","CP037")=="BA"x, "bracket CP037 BA"
call check .Ebcdic~toEbcdic("[","CP1047")=="AD"x, "bracket CP1047 AD differs"
call check .Ebcdic~toEbcdic("]","CP037")=="BB"x, "close bracket CP037 BB"
call check .Ebcdic~toEbcdic("]","CP1047")=="BD"x, "close bracket CP1047 BD differs"
call check .Ebcdic~toEbcdic("|","CP037")=="4F"x, "pipe CP037 4F"
call check .Ebcdic~toEbcdic("^","CP037")=="B0"x, "caret CP037 B0"
call check .Ebcdic~toEbcdic("^","CP1047")=="5F"x, "caret CP1047 5F differs"
call check .Ebcdic~differences~items=3, "exactly three printable differences"
mangled=.Ebcdic~fromEbcdicLenient(.Ebcdic~toEbcdic('{"a":[1,2]}',"CP037"),"CP1047")
call check mangled\='{"a":[1,2]}', "wrong code page mangles brackets:" mangled
call check .Ebcdic~fromEbcdic(.Ebcdic~toEbcdic('{"a":[1,2]}',"CP1047"),"CP1047")='{"a":[1,2]}', "right code page round trips"
call expectError "unknown code page refused", '.Ebcdic~toEbcdic("x","CP500")'
call expectError "non-ASCII refused", '.Ebcdic~toEbcdic("caf"||"E9"x,"CP037")'

v=.JsonParser~parse('{"a":[1,2.5,true,null,"x\"y"],"b":{"c":-3}}')
call check .JsonWriter~write(v)='{"a":[1,2.5,true,null,"x\"y"],"b":{"c":-3}}', "JSON round trip nested"
call expectError "trailing text refused", '.JsonParser~parse("{} junk")'
call expectError "bad escape refused", '.JsonParser~parse("\"\\q\"")'
call expectError "unicode beyond ASCII refused named", '.JsonParser~parse("\"\\u00e9\"")'

schema=.JsonParser~parse(.stream~new("examples/order-schema.json")~arrayin~makestring)
order=.stream~new("examples/order.json")~arrayin~makestring
flat=.FlatRecord~jsonToFlat(order,schema,"CP037")
call check flat~length=.FlatRecord~recordLength(schema), "flat length matches schema" flat~length
call check flat~length=93, "order record 93 bytes"
back=.FlatRecord~flatToJson(flat,schema,"CP037")
call check back~pos('"customer":"ACME LTD"')>0, "customer survives"
call check back~pos('"total":123.45')>0, "total survives with decimals"
call check back~pos('"paid":true')>0, "boolean survives"
call check back~pos('"sku":"WIDGET-1"')>0, "array line survives"
call check back~pos('"qty":0')>0, "unused OCCURS slot blank not garbage"
flat1047=.FlatRecord~jsonToFlat(order,schema,"CP1047")
call check .FlatRecord~flatToJson(flat1047,schema,"CP1047")=back, "CP1047 record round trips same JSON"
call expectError "string overflow refused not truncated", '.FlatRecord~jsonToFlat("{\"id\":1,\"customer\":\""copies("X",21)"\",\"total\":1,\"paid\":true,\"lines\":[]}",schema,"CP037")'
call expectError "extra decimals refused not rounded", '.FlatRecord~jsonToFlat("{\"id\":1,\"customer\":\"A\",\"total\":1.234,\"paid\":true,\"lines\":[]}",schema,"CP037")'
call expectError "missing required refused", '.FlatRecord~jsonToFlat("{\"id\":1}",schema,"CP037")'
call expectError "too many array items refused", '.FlatRecord~jsonToFlat("{\"id\":1,\"customer\":\"A\",\"total\":1,\"paid\":true,\"lines\":[{},{},{},{}]}",schema,"CP037")'
call expectError "short record refused", '.FlatRecord~flatToJson(flat~left(10),schema,"CP037")'

cb=.CopybookGenerator~generate(schema)
call check cb~pos("01  ORDER-RECORD.")>0, "copybook record level"
call check cb~pos("PIC X(20)")>0, "copybook string PIC"
call check cb~pos("PIC S9(7)V9(2)")>0, "copybook decimal PIC"
call check cb~pos("OCCURS 3 TIMES")>0, "copybook OCCURS"

gw=.JsonGateway~new(schema,"CP037")
r=gw~handle(5120,order); call check r~left(3)="OK ", "gateway JSON2FLAT"
call check gw~handle(5121,r~substr(4))~pos("ACME LTD")>0, "gateway FLAT2JSON"
call check gw~handle(5122,"{}")="OK VALID", "gateway VALIDATE"
call check gw~handle(5123,"")~pos("ORDER-RECORD")>0, "gateway COPYBOOK"
call check gw~handle(9999,"")~pos("JSONB-040")>0, "gateway unknown op named"
call check gw~handle(5120,"not json")~left(3)="ERR", "gateway bad JSON named error not crash"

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
::requires "src/JsonBoundary.cls"
