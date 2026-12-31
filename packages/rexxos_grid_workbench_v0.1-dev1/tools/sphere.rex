/* sphere.rex SPEC OUTDIR -- makes a sphere package from one plain text file, and its test.  No JSON is written by hand.
 * Architecture: Tom Dyer (a sphere for each version).  Coding: Claude (Opus 5.6), 31 Dec 2026.
 *   . $BENCH/env.sh ; rexx tools/sphere.rex my.sphere /tmp/out      -> /tmp/out/NAME_vVERSION, ready for tools/submit.sh
 * The spec, one thing on a line, a long one stays on its one line:
 *   ID x | VERSION 0.1-dev1 | NAME oorexx_x_sphere | TITLE .. | PURPOSE .. | AUTHORITY who designed, coded, wrote | WRITER Claude (Sonnet 5.6)
 *   PACKAGE packages/x_v0.1-dev1 | PASS the Autobuild run | FIELD what was not tested | CHANGE what is new
 *   SOURCE key file            a file of the package (relative to it), pinned by its SHA-256
 *   SECTION id title
 *   ARTICLE id section title   then for this article:  S: summary   I: invariant (1 or more)   P: step   V: key what it proves (1 or more)   R: ids
 *   RULE topic: text           decisions and lessons, 3 or more
 * A line that starts with # is a remark. */
parse arg spec out .
root=value('ALCHEMY_REPO_ROOT', , 'ENVIRONMENT')
if spec=='' | out=='' | root=='' then call stop 'usage: rexx sphere.rex SPEC OUTDIR   (ALCHEMY_REPO_ROOT set: . env.sh)'
h=.directory~new; sources=.directory~new; order=.array~new; sections=.array~new; arts=.array~new; rules=.array~new; a=.nil; n=0
f=.stream~new(spec); if f~open('read')\=='READY:' then call stop 'cannot read' spec
do while f~lines>0
  l=f~lineIn~strip; n+=1
  if l=='' | l~left(1)=='#' then iterate
  parse var l w rest; rest=rest~strip
  select
    when wordPos(w, 'ID VERSION NAME TITLE PURPOSE AUTHORITY WRITER PACKAGE PASS FIELD CHANGE')>0 then h[w]=rest
    when w=='SOURCE' then do; parse var rest k p; order~append(k); sources[k]=p~strip; end
    when w=='SECTION' then do; parse var rest i t; s=.directory~new; s['id']=i; s['title']=t~strip; sections~append(s); end
    when w=='ARTICLE' then do; parse var rest i sec t; a=.directory~new; a['kind']='article'; a['id']=i; a['section']=sec; a['title']=t~strip; a['summary']=''; a['invariants']=.array~new; a['procedure']=.array~new; a['related']=.array~new; a['provenance']=.array~new; arts~append(a); end
    when w=='RULE' then do; parse var rest t ':' x; r=.directory~new; r['topic']=t~strip; r['rule']=x~strip; rules~append(r); end
    when a==.nil then call stop 'line' n': not known:' l~left(60)
    when w=='S:' then a['summary']=(a['summary'] rest)~strip
    when w=='I:' then a['invariants']~append(rest)
    when w=='P:' then a['procedure']~append(rest)
    when w=='R:' then do x over rest~makeArray(' '); if x\=='' then a['related']~append(x); end
    when w=='V:' then do; parse var rest k c; v=.directory~new; v['key']=k; v['claim']=c~strip; a['provenance']~append(v); end
    otherwise call stop 'line' n': not known:' l~left(60)
  end
end
f~close
do k over .array~of('ID', 'VERSION', 'NAME', 'TITLE', 'PURPOSE', 'AUTHORITY', 'WRITER', 'PACKAGE', 'PASS', 'FIELD', 'CHANGE'); if \h~hasIndex(k) then call stop 'the spec has no line' k; end
if arts~items=0 | sections~items=0 | order~items=0 then call stop 'a sphere needs a SOURCE, a SECTION and an ARTICLE'
if rules~items<3 then call stop 'three RULE lines or more'
d=out'/'h['NAME']'_v'h['VERSION']; if SysFileExists(d) then call stop d 'is there already'
p=d'/packs/'h['ID']
do dir over .array~of(p'/articles', p'/corpora', d'/profiles', d'/tests', d'/qualification'); address system 'mkdir -p "'dir'"'; end
src=.directory~new
do k over order
  file=root'/'h['PACKAGE']'/'sources[k]; if \SysFileExists(file) then call stop 'SOURCE' k': no file' file
  o=.array~new; address system 'sha256sum "'file'"' with output using (o); s=.directory~new; s['artifact']=h['PACKAGE']'/'sources[k]; s['sha256']=o[1]~word(1); src[k]=s
end
ids=.set~new; do a over arts; if ids~hasIndex(a['id']) then call stop 'article' a['id'] 'is there twice'; ids~put(a['id']); end
secs=.set~new; do s over sections; secs~put(s['id']); end
start=.array~new
do a over arts
  if \secs~hasIndex(a['section']) then call stop a['id']': no SECTION' a['section']
  if a['summary']=='' | a['invariants']~items=0 | a['provenance']~items=0 then call stop a['id']': it needs S:, I: and V:'
  do r over a['related']; if \ids~hasIndex(r) then call stop a['id']': R: names no article:' r; end
  do v over a['provenance']; if \src~hasIndex(v['key']) then call stop a['id']': V: names no SOURCE:' v['key']; v['artifact']=src[v['key']]['artifact']; v['sha256']=src[v['key']]['sha256']; v~remove('key'); end
  a['sphere']=h['ID']; a['version']=h['VERSION']; a['authority']=h['AUTHORITY']; q=.directory~new; q['status']=h['PASS']; q['field']=h['FIELD']; a['qualification_boundaries']=q
  call put p'/articles/'a['id']'.json', a; start~append(a['id'])
end
s=.directory~new; s['kind']='sphere'; s['id']=h['ID']; s['version']=h['VERSION']; s['title']=h['TITLE']; s['access_policy']=h['ID']'-access'; s['inherits_services_from']=.array~of('oorexx'); s['purpose']=h['PURPOSE']; s['start_here']=start; s['sections']=sections
call put p'/00-sphere.json', s
t=root'/spheres/oorexx_signing_desk_sphere_v0.1-dev1'      /* the access policy (read only) of a published sphere */
s=.json~fromJsonFile(t'/packs/signing-desk/01-access-policy.json'); s['id']=h['ID']'-access'; call put p'/01-access-policy.json', s
s=.directory~new; s['kind']='corpus'; s['id']=h['ID']'.continuity'; s['sphere']=h['ID']; s['title']='Decisions and lessons'; s['records']=rules; call put p'/corpora/'h['ID']'.continuity.json', s
s=.directory~new; s['id']=h['ID']; s['version']=h['VERSION']; s['packs']=.array~of('packs/'h['ID']); call put d'/profiles/'h['ID']'.json', s
s=.directory~new; s['schema']='alchemy.rexxos.sphere.source-manifest/0.1'; s['generated_on']=date('I'); s['repository']='animatedads/alchemy'; s['package_submission']=h['PASS']; s['package_path']=h['PACKAGE']; s['sources']=src; call put d'/SOURCE_MANIFEST.json', s
s=.json~fromJsonFile(t'/integration.json'); s['package']['name']=h['NAME']; s['package']['version']=h['VERSION']; s['tests'][1]['name']=h['ID']'-sphere-structural'; s['publish']['tree']['path']='spheres/'h['NAME']'_v'h['VERSION']; call put d'/integration.json', s
x=.stream~new(t'/tests/test_sphere.rex'); c=x~charIn(1, x~chars); x~close
c=c~changeStr('signing-desk', h['ID'])~changeStr('at least 4 articles', 'at least' arts~items 'articles')~changeStr('articles~items >= 4', 'articles~items >=' arts~items)~changeStr('at least 6 pinned', 'at least' order~items 'pinned')~changeStr("['sources']~items >= 6", "['sources']~items >=" order~items)
b=c~pos('do needle over .array~of('); e=c~pos('0a'x, b); c=c~left(b-1)"do needle over .array~of('Tom Dyer')"c~substr(e)
b=c~pos(' * Architecture:'); e=c~pos('0a'x, b); c=c~left(b-1)' * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5, Opus 5.6).  Made by sphere.rex of rexxos_grid_workbench for' h['WRITER']'.'c~substr(e)
call text d'/tests/test_sphere.rex', c
nl='0a'x
call text d'/README.md', '#' h['ID'] 'sphere v'h['VERSION']||nl||nl||h['PURPOSE']||nl||nl'-' h['AUTHORITY']'.'nl'- Written by:' h['WRITER']'.'nl'- Package:' h['PACKAGE']||nl
call text d'/CHANGELOG.md', '# CHANGELOG'nl||nl'##' h['VERSION'] '('date('I')',' h['WRITER']'; architecture Tom Dyer)'nl||nl||h['CHANGE']||nl
call text d'/qualification/QUALIFICATION.md', 'NOT QUALIFIED in the field.'nl||nl'-' h['PASS']||nl'- Not tested:' h['FIELD']||nl
address system 'rexx "'d'/tests/test_sphere.rex"'; if rc\=0 then call stop 'the sphere does not pass its own test'
say 'SPHERE' d
exit 0
stop: procedure; parse arg why; say 'STOP' why; exit 1
put: procedure; use arg file, obj; call text file, .json~new~toJson(obj); return
text: procedure; use arg file, s; o=.stream~new(file); if o~open('write replace')\=='READY:' then call stop 'cannot write' file; o~charOut(s); o~close; return
::requires 'json.cls'
