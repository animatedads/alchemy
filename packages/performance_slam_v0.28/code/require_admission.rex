parse arg file
if .json~fromJsonFile(file)["clips"]~items=0 then do
 say "No admitted capture; no retarget trial run"
 exit 2
end
exit 0
::requires "json.cls"
