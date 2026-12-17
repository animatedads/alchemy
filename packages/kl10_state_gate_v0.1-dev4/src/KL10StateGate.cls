/* KL10StateGate.cls -- ooRexx-only, read-only KL10_STATE/1 acceptance gate.
 * It consumes architectural freeze files, not live guest objects.
 * No power controls, no host networking and no guest execution.
 * Canonical PAGE/WORD SHA-256 is independently verified via the same
 * sha256sum utility used by the upstream KL10 freeze/load implementation.
 * It remains an integrity-checked CANDIDATE, never an authorized restart.
 */
::options digits 30

::class KL10StateGate public

::method inspect
  use strict arg path
  numeric digits 30
  signal on syntax name InspectFailure
  memFile=.nil
  hashFile=.nil
  stream=.nil
  memStream=.nil
  records=.directory~new
  state=.directory~new
  /* A unique, session-private temporary canonical byte stream.  This file
   * is always deleted, including after invalid checkpoints.  The package
   * uses the already required RexxUtil interface and host sha256sum, not a
   * Python crypto shim or any network service. */
  call rxfuncadd 'SysLoadFuncs','RexxUtil','SysLoadFuncs'
  call SysLoadFuncs
  memFile=SysTempFileName(.File~new('kl10-gate-??????.mem',.File~temporaryPath)~string)
  /* No shell metacharacters may reach the sha256sum command. */
  if memFile='' | verify(memFile,'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_./-')\=0 then
    raise syntax 40.900 array('unsafe KL10 scratch path')
  hashFile=memFile || '.sha'
  memStream=.stream~new(memFile)
  ignored=memStream~open('WRITE REPLACE')
  if memStream~state \= 'READY' then raise syntax 40.900 array('cannot open private canonical memory scratch')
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
    if stream~state='NOTREADY' then leave
    lineNo=lineNo+1
    if line='' then raise syntax 40.900 array('blank KL10 record' lineNo)
    if length(line)>2048 then raise syntax 40.900 array('oversized KL10 state record' lineNo)
    if lineNo=1 then do
      if line\='KL10_STATE 1' then raise syntax 40.900 array('missing KL10_STATE 1 header')
      iterate
    end
    parse var line tag rest
    if tag='END' then do
      if rest\='' | ended=1 then raise syntax 40.900 array('invalid END record')
      ended=1
      ignored=stream~lineIn
      if stream~state\='NOTREADY' then raise syntax 40.900 array('trailing record after END')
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
        if tag\='CPU' then ignored=self~requireFields(tag,rest)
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
        ignored=memStream~lineOut(line)
      end
      when tag='WORD' then do
        parse var rest address value extra
        if pendingWords<=0 | extra\='' | \datatype(address,'W') | -
           address\=nextWord | \self~wordOk(value) then
          raise syntax 40.900 array('invalid WORD order/address/value' lineNo)
        pendingWords=pendingWords-1
        nextWord=nextWord+1
        wordsSeen=wordsSeen+1
        ignored=memStream~lineOut(line)
      end
      when tag='MEMSHA256' then do
        if \self~shaOk(rest) | pagesExpected<0 | pendingWords>0 | -
           pagesSeen\=pagesExpected | wordsSeen\=pagesExpected*512 then
          raise syntax 40.900 array('invalid MEMSHA256 or incomplete memory image')
        /* KL10State~freeze emits one trailing LF even if PAGES is zero.
         * The current record stream is canonical as written by the author;
         * hash those exact bytes, including each record's final LF. */
        if pagesSeen=0 then ignored=memStream~lineOut('')
        ignored=memStream~close
        command='sha256sum ' || memFile || ' > ' || hashFile
        address system command
        if rc\=0 then raise syntax 40.900 array('sha256sum unavailable or failed')
        check=.stream~new(hashFile)
        ignored=check~open('READ')
        if check~state\='READY' then raise syntax 40.900 array('cannot read SHA-256 result')
        hashLine=check~lineIn
        parse var hashLine calculated .
        ignored=check~close
        if \self~shaOk(calculated) then raise syntax 40.900 array('malformed sha256sum output')
        memoryDigest=translate(rest)
        if translate(calculated)\=memoryDigest then
          raise syntax 40.900 array('KL10 memory SHA-256 mismatch at WORD stream')
        records['MEMSHA256']=memoryDigest
      end
      otherwise raise syntax 40.900 array('unknown KL10 state tag:' tag)
    end
  end
  ignored=stream~close
  ignored=memStream~close
  ignored=sysFileDelete(memFile)
  ignored=sysFileDelete(hashFile)
  memFile=.nil
  hashFile=.nil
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
  /* Device attachments are part of the freeze, not optional text ornaments.
   * Current architectural schema only describes APR/PI/PAG, DTE and RH20. */
  if records~hasIndex('DTE') \= records~hasIndex('BUS/128') then
    raise syntax 40.900 array('DTE state/BUS attachment mismatch')
  if records~hasIndex('BUS/128') then do
    if records['BUS/128'] \= '128 DTE KL10_DTE_STATE/4' then
      raise syntax 40.900 array('DTE BUS schema mismatch')
  end
  do code=352 to 380 by 4
    bkey='BUS/' || code
    rkey='RH20/' || code
    if records~hasIndex(bkey) \= records~hasIndex(rkey) then
      raise syntax 40.900 array('RH20 BUS/state attachment mismatch:' code)
    if records~hasIndex(bkey) then do
      if records[bkey] \= code || ' RH20 KL10_RH20_STATE/3' then
        raise syntax 40.900 array('RH20 BUS schema mismatch:' code)
      stateLine=records[rkey]
      parse var stateLine rhCode rhSchema .
      if rhCode\=code | rhSchema\='KL10_RH20_STATE/3' then
        raise syntax 40.900 array('RH20 state schema mismatch:' code)
    end
  end
  do key over records~allIndexes
    if left(key,4)='BUS/' then do
      code=substr(key,5)
      if code\=0 & code\=4 & code\=8 & code\=128 then do
        if code<352 | code>380 | code//4\=0 then
          raise syntax 40.900 array('unrecognised bus attachment:' code)
      end
    end
    if left(key,7)='MBTAPE/' then do
      sep=pos('/',key,8)
      if sep=0 then raise syntax 40.900 array('malformed MBTAPE identity')
      code=substr(key,8,sep-8)
      if \records~hasIndex('RH20/' || code) then
        raise syntax 40.900 array('Massbus tape lacks RH20 state:' key)
      tapeLine=records[key]
      parse var tapeLine tCode unitNumber tSchema .
      if tCode\=code | tSchema\='KL10_MASSBUS_TAPE_STATE/1' then
        raise syntax 40.900 array('Massbus tape schema mismatch:' key)
    end
  end
  state['records']=records
  state['schema']=schema
  state['memoryDigest']=memoryDigest
  state['pages']=pagesSeen
  state['words']=wordsSeen
  state['busCount']=busCount
  state['path']=path
  state['digestVerified']=1
  return state
InspectFailure:
  if stream\=.nil then ignored=stream~close
  if memStream\=.nil then ignored=memStream~close
  if memFile\=.nil then ignored=sysFileDelete(memFile)
  if hashFile\=.nil then ignored=sysFileDelete(hashFile)
  raise propagate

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
  if diffs~items=0 then out['status']='INTEGRITY_VERIFIED_CANDIDATE'
  else out['status']='DIVERGED'
  /* Matching and independently hashed bytes are necessary, not sufficient.
   * The authentic guest lineage, media and machine profile are separate. */
  out['qualified']=0
  return out

/* Explain differences in already inspected snapshots. Values are the exact
 * serialized values. No guest state is changed and missing records remain
 * distinct from zero or NIL. Results are sorted for reproducible evidence. */
::method explain
  use strict arg comparison
  ls=comparison['left']['records']
  rs=comparison['right']['records']
  keys=ls~allIndexes
  keys~sort
  details=.array~new
  do key over keys
    if \rs~hasIndex(key) then do
      details~append(key || ' left=' || ls[key] || ' right=<missing>')
      iterate
    end
    if ls[key]=rs[key] then iterate
    if key='APR' | key='PI' | key='PAG' | key='DTE' then do
      leftRecord=ls[key]
      parse var leftRecord leftSchema leftFields
      rightRecord=rs[key]
      parse var rightRecord rightSchema rightFields
      if leftSchema\=rightSchema then do
        details~append(key || ' left=' || ls[key] || ' right=' || rs[key])
        iterate
      end
      before=details~items
      /* Fields are emitted in the upstream schema order. */
      do i=1 to words(leftFields)
        token=word(leftFields,i)
        split=pos('=',token)
        field=left(token,split-1)
        lv=substr(token,split+1)
        rv='<missing>'
        do j=1 to words(rightFields)
          other=word(rightFields,j)
          if left(other,split)=field || '=' then do
            rv=substr(other,split+1)
            leave
          end
        end
        if lv\=rv then details~append(key || '.' || field || ' left=' || lv || ' right=' || rv)
      end
      if details~items=before then details~append(key || ' serialized order differs')
    end
    else if key='CPU' then do
      names='pc flags halted mode icount'
      do i=1 to words(names)
        lv=word(ls[key],i)
        rv=word(rs[key],i)
        if lv\=rv then details~append('CPU.' || word(names,i) || ' left=' || lv || ' right=' || rv)
      end
    end
    else details~append(key || ' left=' || ls[key] || ' right=' || rs[key])
  end
  keys=rs~allIndexes
  keys~sort
  do key over keys
    if \ls~hasIndex(key) then details~append(key || ' left=<missing> right=' || rs[key])
  end
  return details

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


/* Verify the exact APR, PI and PAG state-field contracts emitted by
 * KL10State~freeze.  Missing fields in an apparently complete freeze must
 * never be silently replaced with guessed reset values. */
::method requireFields private
  use strict arg tag, rest
  select
    when tag='APR' then do
      expectedSchema='KL10_APR_STATE/1'
      keys='resetCount resetDone aprIrq irqEnable irqFlags'
    end
    when tag='PI' then do
      expectedSchema='KL10_PI_STATE/1'
      keys='systemOn channelsOn programRequests inProgress resetCount'
    end
    when tag='PAG' then do
      expectedSchema='KL10_PAG_STATE/1'
      keys='statusWord conoZeroCount conoCount ebPtr ubPtr pageEnabled tops20Page tlbFlushCount dataoCount lastDatao currentAcBlock previousAcBlock previousContextSection'
    end
    when tag='DTE' then do
      expectedSchema='KL10_DTE_STATE/4'
      keys='statusInternal count resetCount servicePending monitorMode serviceCount txHex rxHex'
    end
    otherwise raise syntax 40.900 array('unknown device state tag:' tag)
  end
  parse var rest schema tail
  if schema\=expectedSchema then raise syntax 40.900 array('invalid' tag 'state schema')
  found=.directory~new
  do i=1 to words(tail)
    token=word(tail,i)
    equalAt=pos('=',token)
    if equalAt<=1 | equalAt=length(token) then
      raise syntax 40.900 array('invalid' tag 'state field')
    key=substr(token,1,equalAt-1)
    val=substr(token,equalAt+1)
    if wordpos(key,keys)=0 | found~hasIndex(key) then
      raise syntax 40.900 array('unexpected or duplicate' tag 'state field:' key)
    if tag='DTE' & (key='txHex' | key='rxHex') then do
      if val\='NIL' & val\='EMPTY' & verify(translate(val),'0123456789ABCDEF')\=0 then
        raise syntax 40.900 array('malformed DTE hexadecimal state')
    end
    else if tag='PAG' & (key='statusWord' | key='ebPtr' | key='ubPtr' | key='lastDatao') then do
      if val\='NIL' & \self~wordOk(val) then
        raise syntax 40.900 array('invalid PAG numeric-or-NIL state')
    end
    else if \self~wordOk(val) then
      raise syntax 40.900 array('invalid' tag 'numeric state field:' key)
    found[key]=val
  end
  if found~items\=words(keys) then raise syntax 40.900 array('incomplete' tag 'state fields')
  return 1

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
