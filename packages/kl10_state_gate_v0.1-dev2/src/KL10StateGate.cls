/* KL10StateGate.cls -- ooRexx-only, read-only KL10_STATE/1 acceptance gate.
 * It consumes architectural freeze files, not live guest objects.
 * No power controls, no host networking and no guest execution.
 * Memory SHA values are COMPARED but not independently recalculated here.
 * Consequently the strongest status is CANDIDATE_ONLY, never QUALIFIED.
 */
::options digits 30

::class KL10StateGate public

::method inspect
  use strict arg path
  numeric digits 30
  records=.directory~new
  state=.directory~new
  stream=.stream~new(path)
  opened=stream~open('read')
  if stream~state \= 'READY' then raise syntax 40.900 array('cannot open KL10 state:' path)
  lineNo=0
  acCount=0
  busCount=0
  busExpected=-1
  pagesExpected=-1
  pagesSeen=0
  wordsSeen=0
  pendingWords=0
  nextWord=-1
  memoryDigest=''
  ended=0
  schema=''
  do forever
    line=stream~lineIn
    if line='' then leave
    lineNo=lineNo+1
    if length(line)>2048 then raise syntax 40.900 array('oversized KL10 state record' lineNo)
    if lineNo=1 then do
      if line\='KL10_STATE 1' then raise syntax 40.900 array('missing KL10_STATE 1 header')
      iterate
    end
    parse var line tag rest
    if tag='END' then do
      if rest\='' | ended=1 then raise syntax 40.900 array('invalid END record')
      ended=1
      if stream~lineIn\='' then raise syntax 40.900 array('trailing record after END')
      leave
    end
    if ended=1 | memoryDigest\='' then raise syntax 40.900 array('record after MEMSHA256')
    select
      when tag='SCHEMA' then do
        if schema\='' | \self~shaOk(rest) then raise syntax 40.900 array('invalid or duplicate SCHEMA')
        /* Only the inspected PI-capable KL10_STATE/1 schema is admitted.
         * A changed machine schema must be explicitly reviewed first. */
        if rest \= 'e99f958c094d51fbde38039c9f6d8d9d73280fa0c9ec129acd0f3eebdd7d4708' then
          raise syntax 40.900 array('unrecognized KL10_STATE/1 schema revision')
        schema=rest
        records['SCHEMA']=rest
      end
      when tag='META' then do
        parse var rest metaKey metaValue extra
        if metaKey='' | metaValue='' | extra\='' then raise syntax 40.900 array('invalid META')
        /* Provenance-only, never material for architectural equality. */
      end
      when tag='CPU' | tag='APR' | tag='PI' | tag='PAG' | tag='DTE' then do
        if rest='' | records~hasIndex(tag) then raise syntax 40.900 array('missing or duplicate' tag)
        if tag='CPU' then do
          parse var rest pc flags halted mode icount extra
          if extra\='' | \datatype(pc,'W') | pc<0 | pc>=2**30 | -
             \datatype(flags,'W') | flags<0 | flags>=2**36 | -
             (halted\='0' & halted\='1') | -
             (mode\='EXEC' & mode\='USER') | -
             \datatype(icount,'W') | icount<0 then
            raise syntax 40.900 array('malformed CPU architectural state')
        end
        records[tag]=rest
      end
      when tag='AC' then do
        parse var rest block ac value extra
        if extra\='' | \datatype(block,'W') | \datatype(ac,'W') | -
           block<0 | block>7 | ac<0 | ac>15 | \self~wordOk(value) then
          raise syntax 40.900 array('invalid AC record')
        key='AC/' || block || '/' || ac
        if records~hasIndex(key) then raise syntax 40.900 array('duplicate AC' key)
        records[key]=value
        acCount=acCount+1
      end
      when tag='BUSCOUNT' then do
        if busExpected>=0 | \datatype(rest,'W') | rest<0 | rest>128 then
          raise syntax 40.900 array('invalid BUSCOUNT')
        busExpected=rest
      end
      when tag='BUS' | tag='RH20' | tag='MBTAPE' then do
        if rest='' then raise syntax 40.900 array('empty record' tag)
        parse var rest major tail
        if \datatype(major,'W') | major<0 then raise syntax 40.900 array('invalid key' tag)
        if tag='MBTAPE' then do
          parse var tail minor tail2
          if \datatype(minor,'W') | minor<0 | minor>7 | tail2='' then
            raise syntax 40.900 array('invalid MBTAPE unit')
          key='MBTAPE/' || major || '/' || minor
        end
        else do
          if tail='' then raise syntax 40.900 array('incomplete device record' tag)
          key=tag || '/' || major
        end
        if records~hasIndex(key) then raise syntax 40.900 array('duplicate device record' key)
        records[key]=rest
        if tag='BUS' then busCount=busCount+1
      end
      when tag='PAGES' then do
        if pagesExpected>=0 | \datatype(rest,'W') | rest<0 | rest>8192 then
          raise syntax 40.900 array('invalid PAGES')
        pagesExpected=rest
        records['PAGES']=rest
      end
      when tag='PAGE' then do
        if pagesExpected<0 | pendingWords>0 | \datatype(rest,'W') | -
           rest<0 | rest>8191 | pagesSeen>=pagesExpected then
          raise syntax 40.900 array('invalid PAGE start')
        key='PAGE/' || rest
        if records~hasIndex(key) then raise syntax 40.900 array('duplicate PAGE')
        records[key]='PRESENT'
        pagesSeen=pagesSeen+1
        pendingWords=512
        nextWord=rest*512
      end
      when tag='WORD' then do
        parse var rest address value extra
        if pendingWords<=0 | extra\='' | \datatype(address,'W') | -
           address\=nextWord | \self~wordOk(value) then
          raise syntax 40.900 array('invalid WORD order/address/value' lineNo)
        pendingWords=pendingWords-1
        nextWord=nextWord+1
        wordsSeen=wordsSeen+1
      end
      when tag='MEMSHA256' then do
        if \self~shaOk(rest) | pagesExpected<0 | pendingWords>0 | -
           pagesSeen\=pagesExpected | wordsSeen\=pagesExpected*512 then
          raise syntax 40.900 array('invalid MEMSHA256 or incomplete memory image')
        memoryDigest=translate(rest)
        records['MEMSHA256']=memoryDigest
      end
      otherwise raise syntax 40.900 array('unknown KL10 state tag:' tag)
    end
  end
  ignored=stream~close
  if ended\=1 | schema='' | memoryDigest='' | busExpected<0 | -
     busCount\=busExpected | acCount\=128 | \records~hasIndex('CPU') | -
     \records~hasIndex('APR') | \records~hasIndex('PI') | -
     \records~hasIndex('PAG') | pagesSeen\=pagesExpected | -
     \records~hasIndex('BUS/0') | \records~hasIndex('BUS/4') | \records~hasIndex('BUS/8') then
    raise syntax 40.900 array('incomplete KL10 architectural state')
  if records['BUS/0']\='0 APR KL10_APR_STATE/1' | -
     records['BUS/4']\='4 PI KL10_PI_STATE/1' | -
     records['BUS/8']\='8 PAG KL10_PAG_STATE/1' then
    raise syntax 40.900 array('mandatory KL10 APR/PI/PAG BUS schema mismatch')
  state['records']=records
  state['schema']=schema
  state['memoryDigest']=memoryDigest
  state['pages']=pagesSeen
  state['words']=wordsSeen
  state['busCount']=busCount
  state['path']=path
  state['digestVerified']=0
  return state

::method compare
  use strict arg leftPath,rightPath
  left=self~inspect(leftPath)
  right=self~inspect(rightPath)
  ls=left['records']
  rs=right['records']
  diffs=.array~new
  do key over ls~allIndexes
    if \rs~hasIndex(key) then diffs~append('MISSING_RIGHT ' || key)
    else if ls[key]\=rs[key] then diffs~append('MISMATCH ' || key)
  end
  do key over rs~allIndexes
    if \ls~hasIndex(key) then diffs~append('MISSING_LEFT ' || key)
  end
  out=.directory~new
  out['differences']=diffs
  out['differenceCount']=diffs~items
  out['left']=left
  out['right']=right
  if diffs~items=0 then out['status']='CANDIDATE_ONLY'
  else out['status']='DIVERGED'
  /* A matching unverified MEMSHA256 is no proof the WORD text was authentic.
   * Use the upstream KL10State loader to verify the digest and attachments. */
  out['qualified']=0
  return out

/* Does not assert physical capacity; only checks serialized page bounds.
 * Caller must independently supply the authenticated machine profile. */
::method profileBounds
  use strict arg inspected, installedPages
  if \datatype(installedPages,'W') | installedPages<512 | installedPages>8192 | -
     installedPages // 512 \= 0 then
    raise syntax 40.900 array('installed page profile must be 512-word-page multiple in 512..8192')
  records=inspected['records']
  do key over records~allIndexes
    if left(key,5)='PAGE/' then do
      page=substr(key,6)
      if page>=installedPages then return 'OUT_OF_PROFILE'
    end
  end
  return 'WITHIN_PROFILE_ONLY'

::method wordOk private
  use strict arg value
  numeric digits 30
  if \datatype(value,'W') then return 0
  if value<0 | value>=2**36 then return 0
  return 1

::method shaOk private
  use strict arg value
  if length(value)\=64 then return 0
  return verify(translate(value),'0123456789ABCDEF')=0
