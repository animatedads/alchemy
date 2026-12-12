/* Website Publisher v0.5: native ooRexx candidate admission.
 * The browser, user supplied JSON and NoSQLServer wrapper grant NO authority.
 * No Python, PHP, shell command, direct SQL or web listener in this path.
 * The output is only a validated local content snapshot for a later
 * independently-authorised site preview/release step.
 */
::class CmsPublisherCandidateGate public

::method init
  expose slugs
  slugs=.array~of('home','alchemy','visualisation','audio-analysis', -
    'video-analysis','secure-protocols','intelligent-software','contact','privacy')

::method admit
  expose slugs
  use strict arg raw
  if \raw~isA(.String) | raw~length=0 | raw~length>3000000 then -
    raise syntax 93.900 additional('CANDIDATE_SIZE_OR_TYPE')
  /* JSON.cls is the native ooRexx distribution parser. It overwrites duplicate
   * keys, so scan keys separately before allowing the parser to construct data. */
  guard=.CmsPublisherDuplicateGuard~new
  guard~check(raw)
  packet=.json~fromJSON(raw)
  self~object(packet,'ENVELOPE')
  native=.nil
  if packet['schema']=='alchemy.website.publisher.native-record/0.2' then do
    self~allow(packet,'schema provider backend authority revision parent_revision document','NATIVE_FIELDS')
    self~expect(packet,'provider','NoSQLServer')
    self~expect(packet,'backend','SQLITE_NATIVE_READWRITE')
    self~expect(packet,'authority','CANDIDATE_ONLY')
    self~revision(packet['revision'],'NATIVE_REVISION')
    if packet['revision']<1 then raise syntax 93.900 additional('NATIVE_REVISION_NOT_POSITIVE')
    self~revision(packet['parent_revision'],'NATIVE_PARENT')
    if \packet['document']~isA(.JsonString) then -
      raise syntax 93.900 additional('NATIVE_DOCUMENT_TYPE')
    native=packet['revision']
    text=packet['document']~string
    guard~check(text)
    packet=.json~fromJSON(text)
    self~object(packet,'INNER_ENVELOPE')
  end
  self~allow(packet,'schema site authority revision pages','EXPORT_FIELDS')
  self~expect(packet,'schema','alchemy.website.publisher.export/0.1')
  self~expect(packet,'site','rasenfalcon.com')
  self~expect(packet,'authority','CANDIDATE_ONLY')
  self~revision(packet['revision'],'EDITORIAL_REVISION')
  pages=packet['pages']
  self~object(pages,'PAGES')
  if pages~items<>slugs~items then raise syntax 93.900 additional('PAGE_COUNT')
  do slug over slugs
    if \pages~hasIndex(slug) then raise syntax 93.900 additional('MISSING_PAGE:'slug)
    page=pages[slug]
    self~object(page,'PAGE:'slug)
    self~allow(page,'slug title nav_label eyebrow headline intro summary sections related status','PAGE_FIELD:'slug)
    self~expect(page,'slug',slug)
    do field over .array~of('title','nav_label','eyebrow','headline','intro','summary')
      if \page~hasIndex(field) then raise syntax 93.900 additional('MISSING_TEXT:'slug':'field)
      value=page[field]
      if \value~isA(.JsonString) | value~string~strip=='' then -
        raise syntax 93.900 additional('BAD_TEXT:'slug':'field)
    end
    if page['status']\='candidate' & page['status']\='approved' then -
      raise syntax 93.900 additional('BAD_STATUS:'slug)
    sections=page['sections']
    if \sections~isA(.Array) then raise syntax 93.900 additional('SECTIONS_TYPE')
    if sections~items<2 | sections~items>64 then raise syntax 93.900 additional('SECTIONS_COUNT')
    do section over sections
      self~object(section,'SECTION:'slug)
      self~allow(section,'heading body points','SECTION_FIELDS:'slug)
      do field over .array~of('heading','body')
        if \section~hasIndex(field) then raise syntax 93.900 additional('MISSING_SECTION_FIELD')
        value=section[field]
        if \value~isA(.JsonString) | value~string~strip=='' then -
          raise syntax 93.900 additional('BAD_SECTION_FIELD')
      end
      if section~hasIndex('points') then do
        points=section['points']
        if \points~isA(.Array) | points~items>100 then -
          raise syntax 93.900 additional('INVALID_POINTS')
        do pt over points
          if \pt~isA(.JsonString) then raise syntax 93.900 additional('INVALID_POINT_TYPE')
        end
      end
    end
    if page~hasIndex('related') then do
      related=page['related']
      if \related~isA(.Array) then raise syntax 93.900 additional('RELATED_TYPE')
      do link over related
        if \link~isA(.JsonString) | \pages~hasIndex(link~string) then -
          raise syntax 93.900 additional('INVALID_RELATED_LINK')
      end
    end
    /* Imported 'approved' labels are emphatically not approval. */
    page['status']='candidate'
  end
  admitted=.directory~new
  admitted['schema']='alchemy.website.publisher.admitted/0.1'
  admitted['site']='rasenfalcon.com'
  admitted['state']='CANDIDATE_UNREVIEWED'
  admitted['authority']='NONE'
  admitted['native_revision_verified']=.json~false
  admitted['production_build_allowed']=.json~false
  admitted['editorial_revision']=packet['revision']
  admitted['native_revision']=native
  admitted['pages']=pages
  return admitted

::method expect private
  use strict arg obj,key,value
  if \obj~hasIndex(key) | obj[key]\=value then -
    raise syntax 93.900 additional('UNEXPECTED:'key)

::method allow private
  use strict arg obj,keys,label
  do key over obj~allIndexes
    if wordpos(key,keys)=0 then raise syntax 93.900 additional(label':'key)
  end

::method object private
  use strict arg obj,label
  if \obj~isA(.Directory) then raise syntax 93.900 additional(label'_MUST_BE_OBJECT')

::method revision private
  use strict arg n,label
  if n==.nil | n~isA(.JsonString) | n~isA(.JsonBoolean) | \datatype(n,'W') then -
    raise syntax 93.900 additional(label'_TYPE')
  if n<0 | n>9007199254740991 then raise syntax 93.900 additional(label'_RANGE')

/* Unlike plain .json~fromJSON, reject duplicate keys including escaped aliases.
 * A recursive lexical walk of the original bytes detects every object level;
 * final JSON grammar and string escapes are independently checked by json.cls.
 */
::class CmsPublisherDuplicateGuard public
::method check
  expose raw pos len
  use strict arg raw
  pos=1; len=raw~length
  self~value
  self~ws
  if pos<=len then raise syntax 93.900 additional('JSON_TRAILING_DATA')
  return 1

::method ch private
  expose raw pos len
  if pos>len then return ''
  return raw~substr(pos,1)

::method ws private
  expose pos
  do while self~ch\=='' & pos(self~ch,'200d0a09'x)>0
    pos+=1
  end

::method value private
  expose pos
  self~ws
  select
    when self~ch='{' then self~object
    when self~ch='[' then self~array
    when self~ch='"' then token=self~string
    otherwise do
      start=pos
      do while self~ch\=='' & pos(self~ch,'200d0a09'x)=0 & pos(self~ch,',}]')=0
        pos+=1
      end
      if start=pos then raise syntax 93.900 additional('EMPTY_JSON_VALUE')
    end
  end
  return 1

::method object private
  expose pos
  pos+=1; self~ws
  if self~ch='}' then do;pos+=1;return;end
  indexes=.table~new
  do forever
    if self~ch\='"' then raise syntax 93.900 additional('JSON_OBJECT_KEY_EXPECTED')
    quoted=self~string
    key=.json~fromJSON(quoted)~string
    if indexes~hasIndex(key) then raise syntax 93.900 additional('DUPLICATE_JSON_KEY:'key)
    indexes[key]=1
    self~ws
    if self~ch\=':' then raise syntax 93.900 additional('JSON_COLON_EXPECTED')
    pos+=1
    self~value
    self~ws
    if self~ch='}' then do;pos+=1;return;end
    if self~ch\=',' then raise syntax 93.900 additional('JSON_OBJECT_SEPARATOR')
    pos+=1
    self~ws
  end

::method array private
  expose pos
  pos+=1; self~ws
  if self~ch=']' then do;pos+=1;return;end
  do forever
    self~value
    self~ws
    if self~ch=']' then do;pos+=1;return;end
    if self~ch\=',' then raise syntax 93.900 additional('JSON_ARRAY_SEPARATOR')
    pos+=1
  end

::method string private
  expose pos raw len
  start=pos
  pos+=1
  do while pos<=len
    char=self~ch
    pos+=1
    if char='"' then return raw~substr(start,pos-start)
    if char='5c'x then pos+=1
  end
  raise syntax 93.900 additional('JSON_UNTERMINATED_STRING')

::requires 'json.cls'
