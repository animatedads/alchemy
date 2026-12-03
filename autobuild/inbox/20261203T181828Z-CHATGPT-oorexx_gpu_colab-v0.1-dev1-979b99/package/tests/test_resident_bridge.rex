/* Import standard Python libraries through Alchemy; no Python source file. */
count=0
mock=.ForeignPython~import("unittest.mock")
builtins=.ForeignPython~import("builtins")
runtime=mock~invoke("Mock")
execute=runtime~get("execute_code")
row=.ForeignPython~dict
row~put("output_type",.ForeignPython~text("stream"))
row~put("name",.ForeignPython~text("stdout"))
row~put("text",.ForeignPython~text("REXX_GPU_VALUE:42"||"0a"x))
builtins~invoke("setattr",execute,.ForeignPython~text("return_value"),.array~of(row))
wire=.ColabForeignWire~new(runtime,17)
out=wire~run("print(42)")
call check out~isA(.array) & out~items=1, "native bridge maps Python list to Rexx Array"
call check out[1]["output_type"]=="stream" & out[1]["text"]==("REXX_GPU_VALUE:42"||"0a"x), "native bridge maps Python dict/output fields"
callArgs=execute~get("call_args")
args=callArgs[1]
kwargs=callArgs[2]
call check args[1]=="print(42)", "resident library method received code argument"
call check kwargs["timeout"]=17, "typed keyword passed to library"
call check execute~get("call_count")=1, "one direct Python method invocation"
execute~close; runtime~close; builtins~close; mock~close
say "PASS" count "resident bridge tests; mock runtime, no live Colab"
exit 0
check:
 use arg passed,label
 if passed\=1 then do
   say "FAIL:" label
   exit 1
 end
 count+=1
 say "PASS:" label
 return
::requires "ColabForeignTransport.cls"
