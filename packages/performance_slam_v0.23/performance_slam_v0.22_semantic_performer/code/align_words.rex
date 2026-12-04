/* Architecture: Tom Dyer | Coding: ChatGPT.
   Validate lexical equality against the supplied transcript token sequence. */
parse arg sequence raw output
expected=.json~fromJsonFile(sequence)["words"];s=.stream~new(raw);s~open("read")
words=.array~new;previous=0
do while s~lines>0
 parse value s~linein with a "09"x b "09"x w
 if w~left(1)=="<" | w~left(1)=="[" then iterate
 p=w~pos("(");if p>0 then w=w~left(p-1)
 if words~items>=expected~items then raise syntax 88.900 array("Extra word")
 if w\==expected[words~items+1] then raise syntax 88.900 array("Transcript mismatch" w)
 if a<previous | b<=a then raise syntax 88.900 array("Bad word timing")
 d=.directory~new;d["word"]=w;d["startMs"]=a+0;d["endMs"]=b+0;words~append(d);previous=b
end
s~close
if words~items<>expected~items then raise syntax 88.900 array("Truncated transcript")
o=.directory~new;o["method"]="Exact JSGF transcript constrained alignment; timestamps are acoustic estimates";o["words"]=words
.json~toJsonFile(output,o)
say "Validated" words~items "words in exact transcript order"
::requires "json.cls"
