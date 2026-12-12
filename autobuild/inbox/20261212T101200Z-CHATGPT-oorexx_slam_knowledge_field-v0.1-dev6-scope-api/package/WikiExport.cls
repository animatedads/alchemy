/* Bounded MediaWiki current-revision XML reader.
   Not a general XML engine: supports the documented export subset.
   No DTD, external entities, CDATA, external IO, or markup execution. */
::requires 'KnowledgeField.cls'
::requires 'WikiRevisionGate.cls'
::class WikiExportReader public
::attribute pages get
::attribute bytesRead get
::attribute peakBuffer get
::attribute finished get
::attribute complete get
::attribute quarantined get
::attribute quarantineBudget get
::method init
  expose input source buf chunk limit maxPage maxDepth ended stack pages bytesRead peakBuffer finished state pageSize rootSeen dbname complete declarationSeen maxBytes pipeInput quarantined quarantineBudget utf8Tail xmlAscii utf8Continuation revisionGate
  use strict arg path, source, chunk=65536, limit=8388608, maxPage=16777216, maxDepth=64, maxBytes=.nil, quarantineBudget=0, revisionGate=.nil
  if \source~isInstanceOf(.KnowledgeSource) then raise syntax 93.900 array('Native source required')
  if \chunk~datatype('W') | \limit~datatype('W') | \maxPage~datatype('W') | \maxDepth~datatype('W') then raise syntax 93.900 array('Integer bounds required')
  if chunk < 1 | chunk > 1048576 | limit < chunk | limit > 67108864 | maxPage < limit | maxPage > 134217728 | maxDepth < 4 | maxDepth > 256 then raise syntax 93.900 array('Invalid bounds')
  numeric digits 20
  if maxBytes \== .nil then do
    if \maxBytes~datatype('W') | maxBytes < 1 then raise syntax 93.900 array('Positive byte bound required')
  end
  if quarantineBudget == '' | quarantineBudget~length > 4 | quarantineBudget~verify('0123456789') \= 0 then raise syntax 93.900 array('Invalid quarantine budget')
  if quarantineBudget > 1000 | (quarantineBudget~length > 1 & quarantineBudget~left(1) == '0') then raise syntax 93.900 array('Invalid quarantine budget')
  if revisionGate \== .nil then do
    if \revisionGate~isInstanceOf(.WikiRevisionGate) then raise syntax 93.900 array('Native revision gate required')
    if quarantineBudget \== 0 then raise syntax 93.900 array('Scoped mode cannot quarantine')
  end
  quarantined = 0
  pipeInput = path~isInstanceOf(.WikiPipeInput)
  if pipeInput then do
    if maxBytes == .nil | source~digestKind \== 'BZIP2_SHA256' then raise syntax 93.900 array('Pipe needs a verified compressed source and an explicit byte bound')
    input = path
  end
  else do
    if source~digestKind \== 'XML_SHA256' then raise syntax 93.900 array('Expected raw XML descriptor')
    input = .Stream~new(path)
    if input~open('READ') \== 'READY:' then raise syntax 93.900 array('Cannot open input')
  end
  buf = ''
  utf8Tail = ''
  xmlAscii = '090A0D'x||xrange('20'x,'7F'x)
  utf8Continuation = xrange('80'x,'BF'x)
  ended = .false
  stack = .Array~new
  pages = 0
  bytesRead = 0
  peakBuffer = 0
  finished = .false
  state = .nil
  pageSize = 0
  rootSeen = .false
  complete = .false
  declarationSeen = .false
  dbname = ''

::method close
  expose input ended finished
  input~close
  ended = .true
  finished = .true
::method fail private
  expose input finished ended
  use strict arg reason
  input~close
  finished = .true
  ended = .true
  raise syntax 93.900 array('Wiki export: 'reason)
::method fill private
  expose input buf chunk ended bytesRead peakBuffer limit maxBytes pipeInput utf8Tail
  numeric digits 20
  if ended then return .false
  n = chunk
  if maxBytes \== .nil then n = min(n,maxBytes-bytesRead+1)
  if pipeInput then part = input~read(n)
  else do
    remaining = input~chars
    if remaining = 0 then part = ''
    else do
      part = input~charin(,min(n,remaining))
      if part == '' then self~fail('short read')
    end
  end
  if part == '' then do
    if utf8Tail \== '' then self~fail('truncated UTF-8 scalar')
    ended = .true
    return .false
  end
  bytesRead += part~length
  if maxBytes \== .nil then if bytesRead > maxBytes then self~fail('expanded byte limit')
  self~validateUtf8(part)
  buf ||= part
  peakBuffer = max(peakBuffer,buf~length)
  if buf~length > limit + chunk then self~fail('buffer limit')
  return .true

/* Validate literal bytes without transcoding, Unicode normalization or
   replacement. XML 1.0 Char production and RFC 3629 UTF-8. The ASCII
   fast path skips entire runs in a native String method. A maximum of
   three pending bytes bridge input chunks; lexical content stays exact. */
::method validateUtf8 private
  expose utf8Tail xmlAscii utf8Continuation
  use strict arg part
  data = utf8Tail||part
  utf8Tail = ''
  i = 1
  size = data~length
  do while i <= size
    i = data~verify(xmlAscii,'N',i)
    if i == 0 then return
    lead = c2d(data~substr(i,1))
    select
      when lead >= 194 & lead <= 223 then width = 2
      when lead >= 224 & lead <= 239 then width = 3
      when lead >= 240 & lead <= 244 then width = 4
      otherwise self~fail('invalid UTF-8 lead or XML control')
    end
    if i+width-1 > size then do
      utf8Tail = data~substr(i)
      return
    end
    if data~substr(i+1,width-1)~verify(utf8Continuation) \= 0 then self~fail('invalid UTF-8 continuation')
    second = c2d(data~substr(i+1,1))
    if (lead = 224 & second < 160) | (lead = 240 & second < 144) then self~fail('overlong UTF-8 scalar')
    if lead = 237 & second >= 160 then self~fail('UTF-8 surrogate')
    if lead = 244 & second > 143 then self~fail('UTF-8 scalar above U+10FFFF')
    if lead = 239 & second = 191 then do
      if c2d(data~substr(i+2,1)) >= 190 then self~fail('invalid XML scalar')
    end
    i += width
  end

/* Lexical token: a tag or a complete text node. Chunk boundaries invisible. */
::method token private
  expose buf limit
  do while buf == ''
    if \self~fill then return .nil
  end
  if buf~left(1) \== '<' then do
    do forever
      p = buf~pos('<')
      if p > 0 then leave
      if buf~length > limit then self~fail('text node limit')
      if \self~fill then do
        part = buf
        buf = ''
        return part
      end
    end
    if p-1 > limit then self~fail('text node limit')
    part = buf~left(p-1)
    buf = buf~substr(p)
    return part
  end
  /* Read the whole tag, respecting quoted attribute values. */
  quote = ''
  i = 2
  do forever
    if i > buf~length then do
      if \self~fill then self~fail('truncated tag')
    end
    if i > 16384 then self~fail('tag limit')
    c = buf~substr(i,1)
    if quote \== '' then do
      if c == quote then quote = ''
    end
    else do
      if c == '"' | c == "'" then quote = c
      else if c == '>' then do
        part = buf~left(i)
        buf = buf~substr(i+1)
        return part
      end
    end
    i += 1
  end

/* XML five predefined entities + numeric scalar references, decoded once. */
::method xmlText private
  use strict arg raw
  out = .MutableBuffer~new('')
  offset = 1
  do while offset <= raw~length
    i = raw~pos('&',offset)
    if i = 0 then do
      out~append(raw~substr(offset))
      return out~string
    end
    out~append(raw~substr(offset,i-offset))
    j = raw~pos(';',i+1)
    if j = 0 | j-i > 16 then self~fail('invalid entity')
    name = raw~substr(i+1,j-i-1)
    offset = j+1
    select
      when name == 'amp' then out~append('&')
      when name == 'lt' then out~append('<')
      when name == 'gt' then out~append('>')
      when name == 'quot' then out~append('"')
      when name == 'apos' then out~append("'")
      when name~left(1) == '#' then do
        if name~left(2) == '#x' then do
          digits = name~substr(3)
          if digits == '' | digits~verify('0123456789abcdefABCDEF') \= 0 | digits~length > 6 then self~fail('invalid numeric entity')
          cp = x2d(digits)
        end
        else do
          digits = name~substr(2)
          if digits == '' | digits~verify('0123456789') \= 0 | digits~length > 7 then self~fail('invalid numeric entity')
          cp = digits+0
        end
        if cp = 9 | cp = 10 | cp = 13 | (cp >= 32 & cp <= 55295) | (cp >= 57344 & cp <= 65533) | (cp >= 65536 & cp <= 1114111) then nop
        else self~fail('invalid XML scalar')
        select
          when cp < 128 then out~append(d2c(cp))
          when cp < 2048 then out~append(d2c(192+cp%64)||d2c(128+cp//64))
          when cp < 65536 then out~append(d2c(224+cp%4096)||d2c(128+(cp%64)//64)||d2c(128+cp//64))
          otherwise out~append(d2c(240+cp%262144)||d2c(128+(cp%4096)//64)||d2c(128+(cp%64)//64)||d2c(128+cp//64))
        end
      end
      otherwise self~fail('unknown XML entity')
    end
  end
  return out~string

::method space private
  use strict arg s
  return s~translate('   ','090A0D'x)~strip

/* Attribute parser, including quoted > and entity escapes. */
::method attributes private
  use strict arg rest
  attrs = .StringTable~new
  do while self~space(rest) \== ''
    rest = rest~strip('L')
    do while rest~length > 0 & pos(rest~left(1),'20090A0D'x) > 0
      rest = rest~substr(2)
    end
    p = rest~pos('=')
    if p < 2 then self~fail('invalid attribute')
    name = self~space(rest~left(p-1))
    if name == '' | name~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_:-.') \= 0 then self~fail('invalid attribute name')
    if attrs~hasIndex(name) then self~fail('duplicate attribute')
    rest = rest~substr(p+1)
    do while rest~length > 0 & pos(rest~left(1),'20090A0D'x) > 0
      rest = rest~substr(2)
    end
    q = rest~left(1)
    if q \== '"' & q \== "'" then self~fail('unquoted attribute')
    p = rest~pos(q,2)
    if p = 0 then self~fail('unterminated attribute')
    value = rest~substr(2,p-2)
    if value~pos('<') > 0 then self~fail('invalid attribute markup')
    attrs[name] = self~xmlText(value)
    rest = rest~substr(p+1)
    if rest \== '' & pos(rest~left(1),'20090A0D'x) = 0 then self~fail('attribute separator')
  end
  return attrs

::method path private
  expose stack
  p = ''
  do n over stack
    p ||= '/'n
  end
  return p
/* A main-slot SHA1 descriptor is not a verified hash. This check is
   structural only: MediaWiki base36 SHA1 or 40-digit hexadecimal. */
::method validTextSha1 private
  use strict arg h
  h = h~lower
  if h~length == 31 then return h~verify('0123456789abcdefghijklmnopqrstuvwxyz') == 0
  if h~length == 40 then return h~verify('0123456789abcdef') == 0
  return .false

::method next
  expose source stack state pageSize pages finished rootSeen maxPage maxDepth dbname complete declarationSeen quarantined quarantineBudget revisionGate
  if finished then return .nil
  signal on syntax name parseError
  do forever
    token = self~token
    if token == .nil then do
      if stack~items \= 0 | \rootSeen | dbname \== source~wiki then self~fail('incomplete XML')
      complete = .true
      self~close
      return .nil
    end
    if state \== .nil then do
      pageSize += token~length
      if pageSize > maxPage then self~fail('page limit')
    end
    if token~left(1) \== '<' then do
      /* Only the known direct fields can contain article data. */
      path = self~path
      if state == .nil then do
        if path == '/mediawiki/siteinfo/dbname' then do
          if dbname \== '' then self~fail('duplicate database name')
          dbname = self~xmlText(token)
          if dbname \== source~wiki then self~fail('wrong wiki')
        end
        else if stack~items = 0 | path == '/mediawiki' then do
          if self~space(token) \== '' then self~fail('text outside page or siteinfo')
        end
        iterate
      end
      key = ''
      select
        when path == '/mediawiki/page/title' then key = 'title'
        when path == '/mediawiki/page/ns' then key = 'ns'
        when path == '/mediawiki/page/id' then key = 'id'
        when path == '/mediawiki/page/revision/id' then key = 'revision'
        when path == '/mediawiki/page/revision/model' then key = 'model'
        when path == '/mediawiki/page/revision/format' then key = 'format'
        when path == '/mediawiki/page/revision/text' then key = 'text'
        otherwise nop
      end
      if key \== '' then do
        if state~hasIndex(key'.value') then self~fail('duplicate field text')
        state[key'.value'] = self~xmlText(token~changeStr('0D0A'x,'0A'x)~changeStr('0D'x,'0A'x))
      end
      iterate
    end
    if token~left(2) == '<?' then do
      if \rootSeen & \declarationSeen & token~left(6) == '<?xml ' & token~right(2) == '?>' then do
        decl = self~attributes(token~substr(6,token~length-7))
        if \decl~hasIndex('version') then self~fail('XML version required')
        if decl['version'] \== '1.0' then self~fail('unsupported XML version')
        if decl~hasIndex('encoding') then if decl['encoding']~upper \== 'UTF-8' then self~fail('unsupported XML encoding')
        if decl~hasIndex('standalone') then if decl['standalone'] \== 'yes' & decl['standalone'] \== 'no' then self~fail('invalid standalone declaration')
        do k over decl~allIndexes
          if wordpos(k,'version encoding standalone') = 0 then self~fail('unknown XML declaration field')
        end
        declarationSeen = .true
        iterate
      end
      self~fail('processing instruction not supported')
    end
    if token~left(2) == '<!' then self~fail('DTD/comments/CDATA not supported')
    if token~left(2) == '</' then do
      name = self~space(token~substr(3,token~length-3))
      if stack~items = 0 then self~fail('unexpected close')
      if stack[stack~items] \== name then self~fail('mismatched close')
      path = self~path
      stack~delete(stack~items)
      if path == '/mediawiki/page' then do
        do key over .Array~of('title','ns','id','revision','model','format')
          if \state~hasIndex(key'.value') then self~fail('missing 'key)
        end
        if \state~hasIndex('text') then self~fail('missing revision text')
        content = state~at('text.value')
        if content == .nil then content = ''
        if state~hasIndex('unavailable') & content \== '' then self~fail('unavailable text has content')
        ref = .KnowledgeReference~new(source,state['id.value'],state['revision.value'],state['title.value'])
        reason = 'PRESENT'
        if state~hasIndex('unavailable') then reason = state['unavailable']
        declared = state~at('declaredBytes')
        if declared == .nil then declared = ''
        textSha1 = state~at('textSha1')
        if textSha1 == .nil then textSha1 = ''
        actual = content~length
        verifiedOriginal = .false
        if revisionGate \== .nil then do
          classification = revisionGate~classify(state['ns.value'],reason,declared,textSha1,content)
          if classification == 'VERIFIED_ORIGINAL' then verifiedOriginal = .true
          else do
            reason = classification
            content = ''
          end
        end
        else if declared \== '' & reason == 'PRESENT' then do
          canonical = declared~strip('L','0')
          if canonical == '' then canonical = '0'
          if canonical \== actual then do
            /* Wikimedia documents empty lost revisions retaining the original
               text bytes and SHA1. No vocabulary or invented replacement text. */
            if content == '' & self~validTextSha1(textSha1) then reason = 'MISSING_TEXT'
            else do
              diagnostic = 'text byte count mismatch; page='ref~pageId 'revision='ref~revisionId 'declared='declared 'decoded='actual
              /* No repair or acceptance: bounded, explicit diagnostic quarantine.
                 A positive original length and plausible descriptor are required. */
              if content == '' | canonical == '0' | \self~validTextSha1(textSha1) | quarantineBudget == 0 then self~fail(diagnostic)
              if quarantined >= quarantineBudget then self~fail('quarantine budget exceeded; 'diagnostic)
              if ref~pageId~length > 20 | ref~revisionId~length > 20 then self~fail('quarantine identity limit')
              quarantined += 1
              reason = 'BYTE_MISMATCH'
              content = ''
            end
          end
        end
        redirect = state~at('redirect.value')
        if redirect == .nil then redirect = ''
        article = .WikiArticle~new(ref,state['ns.value'],state['model.value'],state['format.value'],content,redirect,reason == 'PRESENT',reason,declared,textSha1,actual,verifiedOriginal)
        pages += 1
        state = .nil
        return article
      end
      iterate
    end
    body = token~substr(2,token~length-2)
    empty = body~right(1) == '/'
    if empty then body = body~left(body~length-1)
    n = 1
    do while n <= body~length & pos(body~substr(n,1),'20090A0D'x) = 0
      n += 1
    end
    name = body~left(n-1)
    if name == '' | name~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_:-.') \= 0 then self~fail('invalid element name')
    attrs = self~attributes(body~substr(n))
    if stack~items > 0 then do
      if attrs~hasIndex('xmlns') then self~fail('namespace redeclaration unsupported')
    end
    if stack~items = 0 then do
      if rootSeen | name \== 'mediawiki' | empty then self~fail('expected one mediawiki root')
      if \attrs~hasIndex('xmlns') then self~fail('missing export namespace')
      if attrs['xmlns'] \== 'http://www.mediawiki.org/xml/export-0.11/' & attrs['xmlns'] \== 'http://www.mediawiki.org/xml/export-0.10/' then self~fail('unsupported export namespace')
      rootSeen = .true
    end
    oldPath = self~path
    if oldPath == '/mediawiki/page' & wordpos(name,'title ns id redirect restrictions revision upload discussionthreadinginfo') = 0 then self~fail('unexpected page field')
    if oldPath == '/mediawiki/page/revision' & wordpos(name,'id parentid timestamp contributor minor comment origin model format text content sha1') = 0 then self~fail('unexpected revision field')
    if oldPath == '/mediawiki' & name \== 'siteinfo' & name \== 'page' then self~fail('unexpected top-level element')
    if oldPath == '/mediawiki' & name == 'siteinfo' & dbname \== '' then self~fail('duplicate siteinfo')
    if oldPath == '/mediawiki/siteinfo/dbname' then self~fail('nested dbname')
    if state \== .nil then do
      do scalar over .Array~of('/mediawiki/page/title','/mediawiki/page/ns','/mediawiki/page/id','/mediawiki/page/redirect','/mediawiki/page/revision/id','/mediawiki/page/revision/model','/mediawiki/page/revision/format','/mediawiki/page/revision/text')
        if oldPath == scalar then self~fail('nested element in scalar')
      end
    end
    stack~append(name)
    if stack~items > maxDepth then self~fail('depth limit')
    path = self~path
    if path == '/mediawiki/page' then do
      if empty then self~fail('empty page')
      if dbname \== source~wiki then self~fail('missing or wrong siteinfo')
      state = .StringTable~new
      pageSize = token~length
    end
    else if state \== .nil then do
      key = ''
      select
        when path == '/mediawiki/page/title' then key = 'title'
        when path == '/mediawiki/page/ns' then key = 'ns'
        when path == '/mediawiki/page/id' then key = 'id'
        when path == '/mediawiki/page/revision' then key = 'rev'
        when path == '/mediawiki/page/revision/id' then key = 'revision'
        when path == '/mediawiki/page/revision/model' then key = 'model'
        when path == '/mediawiki/page/revision/format' then key = 'format'
        when path == '/mediawiki/page/revision/text' then key = 'text'
        when path == '/mediawiki/page/redirect' then key = 'redirect'
        otherwise nop
      end
      if key \== '' then do
        if state~hasIndex(key) then self~fail('duplicate 'key)
        state[key] = .true
        if key == 'redirect' then do
          if \attrs~hasIndex('title') | attrs['title'] == '' then self~fail('redirect title required')
          state['redirect.value'] = attrs['title']
        end
        if key == 'text' then do
          if attrs~hasIndex('location') then state['unavailable'] = 'EXTERNAL'
          if attrs~hasIndex('deleted') then state['unavailable'] = 'DELETED'
          if attrs~hasIndex('sha1') then state['textSha1'] = attrs['sha1']
          if attrs~hasIndex('bytes') then do
            if attrs['bytes'] == '' | attrs['bytes']~length > 20 | attrs['bytes']~verify('0123456789') \= 0 then self~fail('invalid text byte count')
            state['declaredBytes'] = attrs['bytes']
          end
        end
      end
    end
    if empty then stack~delete(stack~items)
  end

parseError:
  self~close
  raise propagate

/* Only the process input stream. The launcher must additionally attest
   successful decompression, not merely this parser's XML completion. */
::class WikiPipeInput public
::method init
  expose ended
  use strict arg
  ended = .false
::method read
  expose ended
  use strict arg n
  if \n~datatype('W') | n < 1 | n > 1048576 then raise syntax 93.900 array('Invalid pipe read bound')
  if ended then return ''
  part = .input~charin(,n)
  if part~length < n then ended = .true
  return part
::method close
  expose ended
  ended = .true
