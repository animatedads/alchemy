/* Validate semantic resource output using ooRexx only. */
parse arg path
if path = '' then exit 2
parsed=.json~fromJsonFile(path)
if parsed['format']<>'windows-rc-json-v11' then exit 3
if parsed['resources']~items<>10 then exit 4
if parsed['unclassified']~items<>0 then exit 5
if parsed['inactiveLines']~items<>1 then exit 6
expected=.array~of('RT_MANIFEST','ICON','CURSOR','BITMAP','MENU','DIALOGEX','STRINGTABLE','ACCELERATORS','VERSIONINFO','RCDATA')
do i=1 to expected~items
  if parsed['resources'][i]['type']<>expected[i] then exit 7
end
say 'PASS Windows RC v11 resource corpus fixture (10 resource kinds)'
::requires 'json.cls'