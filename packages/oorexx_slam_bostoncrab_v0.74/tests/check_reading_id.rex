/* check_reading_id.rex - a reading's id, references across readings, and */
/* things in the world (v0.47). v0.48: SHA-256 runs on OpenSSL through    */
/* Foreign Runtime (crypto.cls's provider), and must.                       */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/* usage: rexx tests/check_reading_id.rex <package dir> <story dir> <out>  */
/*   SHA-256 gives the published test values; a reading's id is fixed by  */
/*   its inputs and build and changes with either; E03 is written short    */
/*   inside its reading and carries the reading outside it; links and      */
/*   Wikidata and Wikipedia references come back from the JSON exactly;    */
/*   a link that is not valid is refused. Writes <out> (a reading with      */
/*   links) for reading_view's links view.                                  */
parse arg pkg story out .
fails = 0
checks = 0
how = bostonFastCrypto()
say 'crypto:' how

/* SHA-256 is crypto.cls on Foreign Runtime, the deployment path (v0.48) */
call check sha('abc') == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad' & bostonCryptoProvider() == 'foreign.openssl.crypto', 'SHA-256 runs on Foreign Runtime (provider:' bostonCryptoProvider()')'

/* SHA-256: FIPS 180-4 test values, and a message over one block */
call check sha('') == 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', 'SHA-256 of the empty string'
call check sha('abc') == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', 'SHA-256 of "abc"'
call check sha('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq') == '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1', 'SHA-256 of the 56-byte test message (two blocks)'
call check sha('a'~copies(1000)) == '41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3', 'SHA-256 of 1000 "a"s (16 blocks)'

/* the id: fixed by the inputs and the build */
r1 = readStory(story, '')
r2 = readStory(story, '')
id = r1~id
call check id~left(7) == 'sha256:' & id~length = 71 & verify(id~substr(8), '0123456789abcdef') = 0, 'the id is sha256: and 64 hex digits ('id')'
call check r2~id == id, 'the same story on the same build gives the same id'
call check sha(r1~idSource) == id~substr(8), 'the id is the SHA-256 of ~idSource'
call check r1~idSource~pos('line:') > 0, 'the id covers the lines given'
r3 = readStory(story, 'zebedee')
call check r3~id \== id, 'one more cast name gives another id'
v = r1~tree['reader']['vocabulary']
call check v~length = 64 & verify(v, '0123456789abcdef') = 0, 'the build names the vocabulary by its SHA-256'
/* crypto's native ooRexx SHA-256, the fallover, gives the same digest */
sw = .CryptoLibraryBuild~referenceSwitch
.CryptoLibraryBuild~referenceSwitch = .nil
call check sha(r1~idSource) == id~substr(8), 'native ooRexx SHA-256 gives the same id'
.CryptoLibraryBuild~referenceSwitch = sw
call check r1~tree['reader']['build']~pos('READER='.Reader~module_version) > 0, 'the build names the Reader version'

/* observations: the choices are part of the input */
oa = .IdObs~words('The engagement lasted two hours .')
oa[2]~senses = .array~of(.IdSense~new('battle', 0.2), .IdSense~new('betrothal', 0.8))
ob = .IdObs~words('The engagement lasted two hours .')
ob[2]~senses = .array~of(.IdSense~new('battle', 0.7), .IdSense~new('betrothal', 0.3))
call check obsId(pkg, oa) == obsId(pkg, oa), 'the same observations and choices give the same id'
call check obsId(pkg, oa) \== obsId(pkg, ob), 'other probabilities give another id'
oc = .IdObs~words('The engagement lasted two hours .')
call check obsId(pkg, oc) \== obsId(pkg, oa), 'no choice and a choice give different ids'

/* references inside and outside the reading */
e1 = .nil
do ld over r1~tree['entities']~allIndexes
  e1 = ld
  leave
end
ents = r1~tree['propositions']
ref = .nil
do pid over ents~allIndexes
  rr = ents[pid]['roles']
  if rr == .nil then iterate
  do rn over rr~allIndexes
    if rr[rn]~isInstanceOf(.BostonRef) then do
      ref = rr[rn]
      leave
    end
  end
  if ref \== .nil then leave
end
call check ref \== .nil, 'a role holds an entity reference'
if ref \== .nil then do
  call check ref~reading == id, 'an entity reference knows its reading'
  call check ref~fullJson == '{"entity":"'ref~id'","reading":"'id'"}', 'outside its reading, an entity carries the reading:' ref~fullJson
end
j1 = r1~toJson
call check j1~pos('"reading"') = 0, 'inside its reading, no reference carries the reading'
call check j1~pos('"id": "'id'"') > 0, 'the file names its id'

/* links and things in the world */
q = .ExternalRef~new('wikidata', .json~fromJson('{"wikidata":"Q1","resolved":"Q2"}'))
w = .ExternalRef~new('wikipedia', .json~fromJson('{"wikipedia":"enwiki","pageid":12345,"revision":678,"section":"History"}'))
mine = .BostonRef~new('entity', e1, id)
other = .BostonRef~new('entity', 'E07', 'sha256:'~left(7)||'0'~copies(64))
c = r1~reader~cs~concept('battle')
call check c \== .nil, 'the build knows battle'
call check r1~addLink(.BostonLink~new('denotes', mine, q, 'check_reading_id', 'candidate', 0.7)), 'a denotes link is added'
call check r1~addLink(.BostonLink~new('matches', q, c, 'check_reading_id', 'accepted')), 'a matches link is added'
call check r1~addLink(.BostonLink~new('cites', other, w, 'check_reading_id')), 'a link from another reading to a Wikipedia section is added'
call check \r1~addLink('denotes'), 'a string is not a link'
signal on syntax name refused
bad = .BostonLink~new('denotes', mine, q, 'check_reading_id', 'maybe')
call check .false, 'a link with status maybe is refused'
signal goOn
refused:
call check .true, 'a link with status maybe is refused'
goOn:
signal off syntax
call check .BostonLink~fromDirectory(.json~fromJson('{"link":"denotes","from":"E01","to":"Q1","by":"x"}')) == .nil, 'a link whose ends are not references is not a link'
j = r1~toJson
call check j~pos('{"entity":"E07","reading":"sha256:') > 0, "another reading's entity is written with its reading"
call check j~pos('"to":{"wikidata":"Q1","resolved":"Q2"}') > 0, 'a Wikidata reference keeps its resolved target'
back = .BostonReading~fromJson(j, r1~reader)
call check back~toJson == j, 'a reading with links comes back from the JSON exactly'
call check back~id == id, 'the id comes back'
ls = back~links
call check ls~items = 3, 'three links come back'
if ls~items = 3 then do
  call check ls[1]~isInstanceOf(.BostonLink), 'a link comes back as a BostonLink'
  call check ls[1]~from~isInstanceOf(.BostonRef) & ls[1]~from~reading == id, 'its entity comes back in this reading'
  call check ls[1]~to~isInstanceOf(.ExternalRef) & ls[1]~to~id == 'Q1' & ls[1]~to~field('resolved') == 'Q2', 'its Wikidata item comes back with its resolved target'
  call check ls[1]~score = 0.7 & ls[1]~status == 'candidate', 'its score and status come back'
  call check ls[2]~to~isInstanceOf(.Concept) & ls[2]~to~id == 'battle', 'a matched concept comes back as the Concept'
  call check ls[3]~from~reading \== id, "another reading's entity keeps its reading"
  call check ls[3]~to~field('pageid') = 12345 & ls[3]~to~field('section') == 'History', 'a Wikipedia section comes back with page and section'
end
/* v0.50: ChatGPT's two cases (REQ-00008721), the round-trip guard, ILI */
rd = r1~reader
cf = .BostonReading~fromJson('{"x":{"concept":"battle","oewn":"00000001-n"},"y":{"concept":"battle","oewn":"00955670-n"},"z":{"concept":"battle"}}', rd)
u = cf~tree['x']
call check u~isInstanceOf(.UnknownConcept), 'a name with another synset is not taken as the build concept'
if u~isInstanceOf(.UnknownConcept) then call check u~reason == 'conflict' & u~buildOewn == '00955670-n' & u~oewn == '00000001-n', 'the conflict keeps both synsets ('u~reason u~oewn u~buildOewn')'
call check cf~tree['y']~isInstanceOf(.Concept), 'a name with its own synset is the build concept'
call check cf~tree['z']~isInstanceOf(.Concept), 'a name alone is the build concept'
call check cf~toJson~pos('"oewn":"00000001-n"') > 0, 'the conflicting synset is written back as given'
fx = .Directory~new
fx['wikipedia'] = 'enwiki'
fx['pageid'] = 12345
fx['revision'] = '007'
fx['section'] = '001'
fx['title'] = '1e5'
xr = .ExternalRef~new('wikipedia', fx)
xj = xr~makeJson
call check xj == '{"wikipedia":"enwiki","pageid":12345,"revision":"007","section":"001","title":"1e5"}', 'Rexx-built values keep their text: 'xj
xb = .BostonReading~fromJson('{"r":'xj'}', rd)~tree['r']
call check xb~makeJson == xj, 'and come back from JSON exactly'
call check xb~field('section') == '001', 'section 001 is still 001 after reading back'
fx['title'] = 'a' || '5c'x || 'u0041'
xu = .ExternalRef~new('wikipedia', fx)
call check \xu~roundTrips, 'a literal backslash-u is flagged: json.cls cannot carry it'
call check \r1~addLink(.BostonLink~new('cites', mine, xu, 'check_reading_id')), 'a link to a reference JSON cannot carry exactly is refused'
call check xr~roundTrips, 'an ordinary reference round-trips'
cs = rd~cs
bt = cs~concept('battle')
call check bt~ili \== '', 'battle has an ILI id ('bt~ili')'
if bt~ili \== '' then call check cs~concept('ili:'bt~ili) == bt, 'its ILI id names it'
call check cs~concept('ili:i0') == .nil, 'an ILI id no synset has names nothing'

if out \== '' then do
  s = .Stream~new(out)
  s~open('write replace')
  s~charOut(j)
  s~close
end
say 'check_reading_id:' checks 'checks,' fails 'failed'
if fails > 0 then exit 1
exit 0

readStory: procedure
  use arg dir, extraCast
  rd = .Reader~new(dir)
  if extraCast \== '' then rd~cast(extraCast)
  rd~readFile(dir'/story.txt')
  return .BostonReading~new(rd, .nil, dir'/story.txt')

obsId: procedure
  use arg dir, sentence
  rd = .Reader~new(dir)
  rd~readObservations(sentence)
  return .BostonReading~new(rd)~id

sha: procedure
  use arg text
  return .SHA256~new(text)~digest~lower

check: procedure expose fails checks
  use arg ok, what
  checks = checks + 1
  if ok then return
  fails = fails + 1
  say 'FAIL' what
  return

::requires 'reading.cls'

::class IdObs
::method module_version class
  return "0.48"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.48"
::method module_lastChanged
  return "2026-12-09"
::attribute string
::attribute concept
::attribute senses
::method words class
  use arg text
  a = .Array~new
  do w over text~subWords
    a~append(self~new(w))
  end
  return a
::method init
  expose string concept senses
  use arg string
  concept = .nil
  senses = .nil
::method makeString
  expose string
  return string

::class IdSense
::method module_version class
  return "0.48"
::method module_lastChanged class
  return "2026-12-09"
::method module_version
  return "0.48"
::method module_lastChanged
  return "2026-12-09"
::attribute concept
::attribute probability
::method init
  expose concept probability
  use arg concept, probability
