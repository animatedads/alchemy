/* Structure and manifest check following the estate's Cornerman sphere
 * layout. Architecture Tom Dyer. Implementation ChatGPT. */
parse source . . me
root=filespec("location",me)||".."
sid="cornerman-code-assist"; pack=root||"/packs/"||sid
sphere=readJson(pack||"/00-sphere.json")
policy=readJson(pack||"/01-access-policy.json")
profile=readJson(root||"/profiles/"||sid||".json")
manifest=readJson(root||"/SOURCE_MANIFEST.json")
corpus=readJson(pack||"/corpora/"||sid||".continuity.json")
integ=readJson(root||"/integration.json")
call chk sphere["id"]==sid & sphere["kind"]=="sphere","sphere id/kind"
call chk sphere["access_policy"]==policy["id"],"access policy matched"
do rule over policy["rules"]
  call chk \rule["actions"]~hasItem("write"),"read only access policy"
end
call chk profile["id"]==sid & profile["packs"]~hasItem("packs/"||sid),"profile"
call chk integ["package"]["kind"]=="sphere" & integ["publish"]["tree"]["path"]=="spheres/oorexx_cornerman_code_assist_gopher_sphere_v"||sphere["version"],"integration publication"
sections=.set~new
do sec over sphere["sections"]
  sections~put(sec["id"])
end
pins=.set~new
do key over manifest["sources"]~allIndexes
  source=manifest["sources"][key]
  call chk source["sha256"]~length==64 & source["sha256"]~verify("0123456789abcdef")==0,"source pin"
  pins~put(source["artifact"] source["sha256"])
end
call SysFileTree pack||"/articles/*.json","files.","FO"
articles=.table~new
do i=1 to files.0
  item=readJson(files.i)
  fileName=filespec("name",files.i)
  call chk fileName==item["id"]||".json","article name"
  articles[item["id"]]=item
end
call chk articles~items>=5,"five required articles"
do a over articles~allItems
  call chk a["sphere"]==sid & a["kind"]=="article" & sections~hasIndex(a["section"]),"article shape"
  call chk a["summary"]~length>100 & a["invariants"]~items>0,"meaningful content and invariants"
  call chk a["provenance"]~items>0,"provenance"
  do prov over a["provenance"]
    call chk pins~hasIndex(prov["artifact"] prov["sha256"]),"article source is pinned"
  end
  do rel over a["related"]
    call chk articles~hasIndex(rel),"related article"
  end
end
do entry over sphere["start_here"]
  call chk articles~hasIndex(entry),"start article"
end
call chk corpus["kind"]=="corpus" & corpus["sphere"]==sid & corpus["records"]~items>=5,"continuity corpus"
say "PASS" sid "sphere:" articles~items "articles," corpus["records"]~items "continuity records," manifest["sources"]~items "pinned sources"
exit 0
chk: procedure
  use arg ok,label
  if \ok then do
    say "FAIL" label
    exit 1
  end
  return
readJson: procedure
  use arg p
  return .json~fromJsonFile(p)
::requires "json.cls"
