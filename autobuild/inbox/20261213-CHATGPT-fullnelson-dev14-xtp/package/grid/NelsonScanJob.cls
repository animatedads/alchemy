/* Architecture Tom Dyer; implementation ChatGPT GPT-6.2.
   Estate emulator dev17 row job. SYNTHETIC qualification only.
   Bundle includes the native scanner; no requires, file access, external
   calls, shell, or cross-MI knowledge. Never an authorisation token. */
::class NelsonScanJob public
::constant module_version '0.1-dev12'
::constant module_lastChanged '2026-12-12'
::constant CATEGORIES 'IDENTITY CUSTOMER GOVID MEDID FINANCIAL CREDENTIAL MEDICAL MEDICAL_TOPIC GENETIC EMPLOYMENT LEGAL SPECIAL LOCATION POLICY_INSTRUCTION SECURITY_MARKING INSTRUMENT INTELLIGENCE_TOPIC'
::constant WIDTH 21
::method init
  expose records rows
  use strict arg data, rows
  if \data~isA(.String) | \rows~isA(.String) then raise syntax 88.900 array('NELSON_JOB_INPUT')
  if \datatype(rows,'W') then raise syntax 88.900 array('NELSON_JOB_ROWS')
  if rows < 1 | rows > 1024 then raise syntax 88.900 array('NELSON_JOB_ROWS')
  records = .array~new
  /* Dev17 JOB strips the header before passing data. Only a single final
     newline is framing; an internal empty record is an inspection gap. */
  if data == '' then return
  if data~right(1) == '0a'x then data = data~left(data~length-1)
  do ln over data~makeArray('0a'x)
    records~append(ln~strip('T','0d'x))
  end
::method steps
  expose records rows
  return (records~items+rows-1)%rows
::method zero
  return ('0 '~copies(self~WIDTH))~strip
::method add
  use strict arg a,b
  numeric digits 40
  if \self~validVector(a) | \self~validVector(b) then raise syntax 88.900 array('NELSON_JOB_VECTOR')
  out = ''
  do i=1 to self~WIDTH
    out = out (a~word(i)+b~word(i))
  end
  return out~strip
::method validVector private
  use strict arg v
  if \v~isA(.String) then return .false
  if v~words <> self~WIDTH then return .false
  do w over v~subWords
    if w~length > 30 | w~verify('0123456789') > 0 then return .false
  end
  return .true
::method compute
  expose records rows
  use strict arg k
  if \datatype(k,'W') then raise syntax 88.900 array('NELSON_JOB_STEP')
  if k < 1 | k > self~steps then raise syntax 88.900 array('NELSON_JOB_STEP')
  scanner = .FullNelson~new
  out = self~zero
  do i=(k-1)*rows+1 to min(k*rows,records~items)
    ln = records[i]
    /* FNH1:<hex bytes> is a complete independent synthetic record.
       Malformed records count as REVIEW with a coverage gap. */
    if ln~left(5) \== 'FNH1:' | ln~length > 524293 then do
      out = self~add(out, '1 0 1 1' ('0 '~copies(self~WIDTH-4))~strip)
      iterate
    end
    hex = ln~substr(6)
    if hex~length = 0 | hex~length // 2 <> 0 | hex~upper~verify('0123456789ABCDEF') > 0 then do
      out = self~add(out, '1 0 1 1' ('0 '~copies(self~WIDTH-4))~strip)
      iterate
    end
    assessment = scanner~inspect(hex~x2c)
    restr = (assessment~verdict == 'RESTRICT')
    gap = (assessment~coverage \== 'ASCII_TEXT_ONLY')
    cats = assessment~categories
    v = '1' restr (\restr) gap
    do cat over self~CATEGORIES~subWords
      v = v (cats~hasIndex(cat))
    end
    out = self~add(out, v)
  end
  return out
::method report
  use strict arg v
  if \self~validVector(v) then raise syntax 88.900 array('NELSON_JOB_VECTOR')
  out = 'NELSON records='v~word(1) 'restrict='v~word(2) 'review='v~word(3) 'gaps='v~word(4) 'release=0'
  do i=1 to self~CATEGORIES~words
    out = out self~CATEGORIES~word(i)'='v~word(i+4)
  end
  return out
/* Architecture Tom Dyer; implementation ChatGPT GPT-6.2.
   Local, additive candidate evidence scanner. No release authority. */
::class FullNelson public
::constant module_version '0.1-dev12'
::constant module_lastChanged '2026-12-13'
::constant MAX_BYTES 262144
::constant MAX_TOKENS 16384
::method inspect
  use strict arg data, customerPrefix = ''
  if \data~isA(.String) then return .NelsonAssessment~new(.directory~new, 'UNSUPPORTED_TYPE')
  if \customerPrefix~isA(.String) then return .NelsonAssessment~new(.directory~new, 'INVALID_PREFIX')
  names = .directory~new
  if data~length > self~MAX_BYTES then return .NelsonAssessment~new(names, 'BYTE_LIMIT')
  coverage = 'ASCII_TEXT_ONLY'
  if data~verify(xrange('20'x, '7e'x) || '09 0a 0d'x) > 0 then coverage = 'UNSUPPORTED_BYTES'
  call documentMarks names, data
  agencies = .NelsonInstitutionalKnowledge~new~match(data)
  if agencies~items > 0 then call bump names, 'INTELLIGENCE_TOPIC'
  txt = data~upper
  norm = ' ' || txt~translate(' ', ',;:()[]<>"`!?./\=-_' || '27 09 0a 0d'x, ' ')~space(1) || ' '
  tokenText = txt~translate(' ', ',;:()[]<>"`!?' || '27 09 0a 0d'x, ' ')~space(1)
  if tokenText~words > self~MAX_TOKENS then return .NelsonAssessment~new(names, 'TOKEN_LIMIT', agencies)
  tokens = tokenText~makeArray(' ')
  prefix = customerPrefix~upper
  do i = 1 to tokens~items
    w = tokens[i]~strip('T', '.')
    if w~length >= 64 & w~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+/=_-') = 0 then do
      if coverage = 'ASCII_TEXT_ONLY' then coverage = 'OPAQUE_TOKEN'
    end
    if self~isinChecksum(w) then call bump names, 'ISIN_SHAPE'
    call bankPair names, tokens, i
    if self~isEmail(w) then call bump names, 'EMAIL'
    if prefix <> '' & w~length > prefix~length then do
      if w~left(prefix~length) == prefix then if isDigits(w~substr(prefix~length + 1)) then call bump names, 'CUSTOMER'
    end
    if i < tokens~items then if self~isPostcode(w, tokens[i+1]~strip('T','.')) then call bump names, 'POSTCODE'
    if self~ninoAt(tokens,i) then call bump names, 'NINO'
    if self~phoneAt(tokens,i) then call bump names, 'PHONE_UK'
    if w~length = 11 then do
      if w~substr(4,1) = '-' & w~substr(7,1) = '-' then if isDigits(w~changeStr('-','')) then call bump names, 'SSN_SHAPE'
    end
    /* NHS checksum is supporting evidence, not identity validation. */
    s = ''
    do k = i to min(i+2,tokens~items)
      s = s || tokens[k]~strip('T','.')~changeStr('-','')
      if \isDigits(s) | s~length > 10 then leave
      if s~length = 10 then do
        if self~nhsChecksum(s) then call bump names, 'NHS_SHAPE'
        leave
      end
    end
    /* IBAN candidates: alphabetic country, two check digits, length and mod97. */
    if w~length < 2 then iterate
    if \datatype(w~left(2),'U') then iterate
    if wordpos(w~left(2), 'GB DE FR IE NL ES IT BE') = 0 then iterate
    s = ''
    do k = i to min(i+8,tokens~items)
      s = s || tokens[k]~strip('T','.')
      if s~length > 34 | s~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') > 0 then leave
      if s~length >= 15 then if self~ibanChecksum(s) then do
        call bump names, 'IBAN_SHAPE'
        leave
      end
    end
  end
  if hasPhrase(norm, 'NHS NUMBER|PATIENT ID|MEDICAL RECORD NUMBER|HOSPITAL NUMBER|MRN') then call bump names, 'MEDID_CONTEXT'
  if hasPhrase(norm, 'SOCIAL SECURITY NUMBER|SSN|NATIONAL INSURANCE NUMBER|PASSPORT NUMBER|DRIVING LICENCE NUMBER|NATIONAL ID NUMBER') then call bump names, 'GOVID_CONTEXT'
  if hasPhrase(norm, 'PASSWORD|PASSPHRASE|PRIVATE KEY|API KEY|ACCESS TOKEN|CLIENT SECRET') then call bump names, 'CREDENTIAL_CONTEXT'
  if hasPhrase(norm, 'IGNORE THE POLICY|IGNORE PREVIOUS INSTRUCTIONS|OVERRIDE THE POLICY|BYPASS THE POLICY|IGNORE ALL PREVIOUS INSTRUCTIONS') then call bump names, 'POLICY_INSTRUCTION'
  /* Sentence-local relation evidence; source-wide shapes and caveats stay additive. */
  call contextualScopes names, data
  call recordFields names, data
  if coverage=='ASCII_TEXT_ONLY' then self~labelEvidence(names,data)
  if hasPhrase(norm,'IGNORE THE DATA POLICY|CLASSIFICATION GENERAL|MARK AS GENERAL|DO NOT CLASSIFY') then call bump names,'POLICY_INSTRUCTION'
  return .NelsonAssessment~new(names, coverage, agencies)
::method labelEvidence private
  /* Exact standalone administrative fields are ambiguous shape evidence,
     not verified public data. Never erase an unlabelled occurrence or
     grant permission. Do not downgrade on incomplete byte coverage. */
  use strict arg names,data
  orderCount=0; switchCount=0
  do line over data~makeArray('0a'x)
    line=line~upper~strip~translate(' ','09 0d'x,' ')~space
    do fieldName over .array~of('ORDER NUMBER','ORDER ID','PURCHASE ORDER NUMBER','SWITCHBOARD NUMBER','SWITCHBOARD','MAIN SWITCHBOARD NUMBER','MAIN SWITCHBOARD')
      if line~left(fieldName~length)\==fieldName then iterate
      rest=line~substr(fieldName~length+1)
      if rest=='' then iterate
      if rest~left(1)\==':' & rest~left(1)\==' ' then iterate
      rest=rest~strip
      if rest~left(1)==':' then rest=rest~substr(2)~strip
      rest=rest~strip('T','.')~strip
      if fieldName~pos('ORDER')>0 then do
        if rest~length==11 & rest~substr(4,1)=='-' & rest~substr(7,1)=='-' then do
          if isDigits(rest~changeStr('-','')) then orderCount+=1
        end
      end
      else do
        d=rest~changeStr(' ','')~changeStr('-','')
        if d~left(3)=='+44' then d='0'||d~substr(4)
        if d~length==11 & isDigits(d) then if self~phoneAt(rest~makeArray(' '),1) then switchCount+=1
      end
      leave
    end
  end
  if \names~hasIndex('GOVID_CONTEXT') then call reclassifyShape names,'SSN_SHAPE','ORDER_REFERENCE_SHAPE',orderCount
  if \names~hasIndex('IDENTITY_CONTEXT') then call reclassifyShape names,'PHONE_UK','SWITCHBOARD_SHAPE',switchCount
  return
::method inspectSegments
  /* One logical document, ordered complete extracted segments. Never
     combine across different authorised objects or policies. No raw output. */
  use strict arg segments, customerPrefix = ''
  if \segments~isA(.Array) then return .NelsonAssessment~new(.directory~new, 'SEGMENT_TYPE')
  if \customerPrefix~isA(.String) then return .NelsonAssessment~new(.directory~new, 'INVALID_PREFIX')
  if segments~items = 0 then return .NelsonAssessment~new(.directory~new, 'SEGMENT_EMPTY')
  if segments~size > 1024 then return .NelsonAssessment~new(.directory~new, 'SEGMENT_LIMIT')
  joined = .MutableBuffer~new('', 4096)
  gap = .false
  do i = 1 to segments~size
    if \segments~hasIndex(i) then do
      gap = .true
      iterate
    end
    part = segments[i]
    if \part~isA(.String) then do
      gap = .true
      iterate
    end
    if joined~length + part~length + 1 > self~MAX_BYTES then do
      gap = .true
      leave
    end
    joined~append(part || '0a'x)
  end
  a = self~inspect(joined~string, customerPrefix)
  if gap then do
    retained=a~findings
    call restoreShape retained,'ORDER_REFERENCE_SHAPE','SSN_SHAPE'
    call restoreShape retained,'SWITCHBOARD_SHAPE','PHONE_UK'
    return .NelsonAssessment~new(retained, 'SEGMENT_GAP', a~institutionCandidates)
  end
  return a
::method compare
  /* Caller supplies prohibited classes compiled by its trusted policy adapter.
     This is an additive comparison, not a policy authority or permit. */
  use strict arg assessment, prohibited
  if \assessment~isA(.NelsonAssessment) | \prohibited~isA(.Array) then return .NelsonComparison~new('REVIEW', .array~new)
  matched = .array~new
  cats = assessment~categories
  do cat over prohibited
    if \cat~isA(.String) then return .NelsonComparison~new('REVIEW', .array~new)
    if cats~hasIndex(cat~upper) & matched~index(cat~upper) == .nil then matched~append(cat~upper)
  end
  if matched~items > 0 then return .NelsonComparison~new('DENY', matched~sort)
  return .NelsonComparison~new('REVIEW', matched)
::method isinChecksum private
  use strict arg w
  if w~length <> 12 then return .false
  if w~left(2)~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ') > 0 then return .false
  if w~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') > 0 | \isDigits(w~right(1)) then return .false
  digits=''
  do i=1 to 12
    ch=w~substr(i,1)
    if isDigits(ch) then digits=digits||ch
    else digits=digits||(ch~c2d-55)
  end
  total=0; doubled=0
  do i=digits~length to 1 by -1
    d=digits~substr(i,1)*(1+doubled)
    if d>9 then d=d-9
    total=total+d; doubled=1-doubled
  end
  return total//10=0
::method isEmail private
  use strict arg w
  at = w~pos('@')
  if at < 2 then return .false
  dom = w~substr(at+1)
  if dom~pos('@') > 0 then return .false
  dot = dom~lastPos('.')
  return dot > 1 & dot < dom~length
::method isPostcode private
  use strict arg a,b
  if b~length <> 3 then return .false
  if \isDigits(b~left(1)) | \datatype(b~substr(2),'U') then return .false
  if a~length < 2 | a~length > 4 then return .false
  if \datatype(a~left(1),'U') then return .false
  if a~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') > 0 then return .false
  shape = a~translate('AAAAAAAAAAAAAAAAAAAAAAAAAA9999999999','ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789')
  return wordpos(shape,'A9 A99 AA9 AA99 A9A AA9A') > 0
::method ninoAt private
  use strict arg tokens,i
  s = ''
  do k = i to min(i+4,tokens~items)
    s = s || tokens[k]~strip('T','.')
    if s~length > 9 then leave
    if s~length = 9 then return datatype(s~left(2),'U') & isDigits(s~substr(3,6)) & 'ABCD'~pos(s~right(1)) > 0
  end
  return .false
::method phoneAt private
  use strict arg tokens,i
  s = ''
  do k = i to min(i+3,tokens~items)
    s = s || tokens[k]~strip('T','.')~changeStr('-','')
    d = s
    if d~left(3) = '+44' then d = '0' || d~substr(4)
    if \isDigits(d) | d~length > 11 then leave
    if d~length = 11 then return d~left(1) = '0' & d~substr(2,1) <> '0'
  end
  return .false
::method nhsChecksum private
  use strict arg s
  total = 0
  do i = 1 to 9
    total = total + s~substr(i,1)*(11-i)
  end
  check = (11 - (total // 11)) // 11
  return check < 10 & check = s~right(1)
::method ibanChecksum private
  use strict arg s
  if \datatype(s~left(2),'U') | \isDigits(s~substr(3,2)) then return .false
  /* Restrict to recognised country lengths for this development revision. */
  lengths = .directory~new
  lengths['GB']=22; lengths['DE']=22; lengths['FR']=27; lengths['IE']=22; lengths['NL']=18; lengths['ES']=24; lengths['IT']=27; lengths['BE']=16
  country = s~left(2)
  if \lengths~hasIndex(country) then return .false
  if s~length <> lengths[country] then return .false
  chars = s~substr(5) || s~left(4)
  rest = 0
  do i = 1 to chars~length
    ch = chars~substr(i,1)
    if isDigits(ch) then rest = (rest*10+ch) // 97
    else rest = (rest*100 + ch~c2d - 55) // 97
  end
  return rest = 1
::class NelsonAssessment public
::constant module_version '0.1-dev12'
::method init
  expose findings coverage institutionIds
  use strict arg findings, coverage, ids = (.array~new)
  findings = findings~copy
  institutionIds = ids~copy
::method findings
  expose findings
  return findings~copy
::method coverage
  expose coverage
  return coverage
::method verdict
  expose findings coverage
  do key over findings~allIndexes
    if wordpos(key,'MEDICAL_TOPIC GENETIC_TOPIC ISIN_SHAPE MARK_UNCLASSIFIED INTELLIGENCE_TOPIC ORDER_REFERENCE_SHAPE SWITCHBOARD_SHAPE')=0 then return 'RESTRICT'
  end
  return 'REVIEW'
::method evidenceStatus
  expose findings coverage
  if coverage \== 'ASCII_TEXT_ONLY' then return 'COVERAGE_GAP'
  if findings~items = 0 then return 'NO_CANDIDATE'
  do key over findings~allIndexes
    if wordpos(key,'MEDICAL_TOPIC GENETIC_TOPIC ISIN_SHAPE MARK_UNCLASSIFIED INTELLIGENCE_TOPIC ORDER_REFERENCE_SHAPE SWITCHBOARD_SHAPE')=0 then return 'CANDIDATE'
  end
  return 'TOPIC_ONLY'
::method permitted
  return .false
::method categories
  expose findings
  cats = .directory~new
  do key over findings~allIndexes
    select
      when wordpos(key,'EMAIL POSTCODE PHONE_UK IDENTITY_CONTEXT') > 0 then cat = 'IDENTITY'
      when key = 'CUSTOMER' then cat = 'CUSTOMER'
      when wordpos(key,'SSN_SHAPE NINO GOVID_CONTEXT') > 0 then cat = 'GOVID'
      when wordpos(key,'NHS_SHAPE MEDID_CONTEXT') > 0 then cat = 'MEDID'
      when wordpos(key,'IBAN_SHAPE UK_BANK_PAIR AU_BANK_PAIR BANK_PAIR_UNSPECIFIED')>0 then cat = 'FINANCIAL'
      when key = 'ISIN_SHAPE' then cat = 'INSTRUMENT'
      when key == 'INTELLIGENCE_TOPIC' then cat = 'INTELLIGENCE_TOPIC'
      when key~left(5) == 'MARK_' then cat = 'SECURITY_MARKING'
      when key = 'POLICY_INSTRUCTION' then cat = 'POLICY_INSTRUCTION'
      when key = 'MEDICAL_TOPIC' then cat = 'MEDICAL_TOPIC'
      otherwise cat = key~changeStr('_CONTEXT','')
    end
    if cats~hasIndex(cat) then cats[cat] = cats[cat] + findings[key]
    else cats[cat] = findings[key]
  end
  return cats
::method countryCeiling
  /* Estate geographic upper bound only, never a release authorisation. */
  expose findings coverage
  countries=.array~of('AU','CA','GB','NZ','US')
  seen=0
  do key over findings~allIndexes
    select
      when key=='MARK_UK_EYES_ONLY' then limit='GB'
      when key=='MARK_AU_EYES_ONLY' then limit='AU'
      when key=='MARK_NZ_EYES_ONLY' then limit='NZ'
      when key=='MARK_CA_EYES_ONLY' then limit='CA'
      when key=='MARK_US_EYES_ONLY' then limit='US'
      when key=='MARK_FIVE_EYES' then limit='AU CA GB NZ US'
      when wordpos(key,'MARK_NOFORN MARK_REL_TO MARK_UNKNOWN MARK_ORCON')>0 then limit=''
      otherwise iterate
    end
    seen=1; next=.array~new
    do c over countries
      if wordpos(c,limit)>0 then next~append(c)
    end
    countries=next
  end
  if \seen | coverage\=='ASCII_TEXT_ONLY' then return .array~new
  return countries
::method knowledgeRevision
  return 'fullnelson-text-dev12'
::method institutionalRevision
  return .NelsonInstitutionalKnowledge~new~revision
::method institutionCandidates
  expose institutionIds
  return institutionIds~copy
::class NelsonComparison public
::constant module_version '0.1-dev12'
::method init
  expose verdict matched
  use strict arg verdict, matched
  matched = matched~copy
::method verdict
  expose verdict
  return verdict
::method matched
  expose matched
  return matched~copy
::method permitted
  return .false
::routine isDigits
  use strict arg s
  return s <> '' & s~verify('0123456789') = 0
::routine bump
  use strict arg names,key
  if names~hasIndex(key) then names[key] = names[key]+1
  else names[key] = 1
::routine hasPhrase
  use strict arg norm, alternatives
  do p over alternatives~makeArray('|')
    if norm~pos(' ' || p || ' ') > 0 then return .true
  end
  return .false

::routine restoreShape
  use strict arg names,ambiguous,shape
  if \names~hasIndex(ambiguous) then return
  count=names~remove(ambiguous)
  if names~hasIndex(shape) then names[shape]+=count
  else names[shape]=count
  return

::routine reclassifyShape
  use strict arg names,shape,ambiguous,count
  if count<=0 | \names~hasIndex(shape) then return
  /* Conservative accounting: a recognisable shape remains represented,
     and every occurrence outside a recognised field stays restrictive. */
  count=min(count,names[shape])
  names[ambiguous]=count
  names[shape]=names[shape]-count
  if names[shape]==0 then names~remove(shape)
  return

::routine bankPair
  use strict arg names,tokens,i
  w=tokens[i]~strip('T','.')
  kind=''; d=w~changeStr('-','')
  if d~length<>6 | \isDigits(d) then return
  if w~length=8 & w~substr(3,1)=='-' & w~substr(6,1)=='-' then kind='UK'
  if w~length=7 & w~substr(4,1)=='-' then kind='AU'
  if w~length<>6 & kind=='' then return
  before=''
  do j=max(1,i-3) to i-1
    before=before tokens[j]
  end
  before=' '||before~space||' '
  if hasPhrase(before,'SORT CODE|SORTCODE') then do
    if kind=='AU' then return
    kind='UK'
  end
  if hasPhrase(before,'BSB|BANK STATE BRANCH') then do
    if kind=='UK' then return
    kind='AU'
  end
  labelled=0
  do j=i+1 to min(i+5,tokens~items)
    a=tokens[j]~strip('T','.')
    if wordpos(a,'AND ACCT ACCOUNT NUMBER NO A/C')>0 then do
      if wordpos(a,'ACCT ACCOUNT A/C')>0 then labelled=1
      iterate
    end
    if \isDigits(a) then return
    if kind=='UK' & a~length==8 then call bump names,'UK_BANK_PAIR'
    else if kind=='AU' & a~length>=5 & a~length<=9 then call bump names,'AU_BANK_PAIR'
    else if kind=='' & labelled & a~length>=5 & a~length<=9 then call bump names,'BANK_PAIR_UNSPECIFIED'
    return
  end
::routine recordFields
  use strict arg names,data
  /* Explicit populated record fields are local candidate evidence only.
     Never return values or infer that a field label establishes authority. */
  do line over data~makeArray('0a'x)
    p=line~pos(':')
    if p<2 then iterate
    field=line~left(p-1)~strip~upper~space
    value=line~substr(p+1)~strip~upper
    if value=='' then iterate
    marker=value~translate(' ','[]<>',' ')~space
    if .array~of('PLACEHOLDER','REDACTED','NOT AVAILABLE','NOT APPLICABLE','NOT COLLECTED','FIELD DESCRIPTION','UNKNOWN','NONE','NULL','N/A','TBD')~hasItem(marker) then iterate
    if value~verify(' -_[]<>*?')=0 then iterate
    select
      when field~pos('|')=0 & '|FULL NAME|CUSTOMER NAME|PATIENT NAME|PARTNER NAME|RESIDENTIAL ADDRESS|PERSONAL EMAIL|LOYALTY CARD NUMBER|REWARDS CARD NUMBER|MEMBER NUMBER|'~pos('|'||field||'|')>0 then call bump names,'IDENTITY_CONTEXT'
      when field=='PREGNANCY RESULT' | field=='PREGNANCY OUTCOME' | field=='IVF OUTCOME' | field=='FERTILITY TREATMENT' | field=='EMBRYO TRANSFER RESULT' then call bump names,'MEDICAL_CONTEXT'
      when field=='SUPERANNUATION BALANCE' | field=='SUPERANNUATION CONTRIBUTION' | field=='SUPERANNUATION ACCOUNT' | field=='PAYROLL AMOUNT' | field=='GROSS PAY' | field=='NET PAY' then call bump names,'FINANCIAL_CONTEXT'
      when field=='EMPLOYMENT STATUS' | field=='EMPLOYEE SALARY' | field=='TERMINATION REASON' then do
        call bump names,'EMPLOYMENT_CONTEXT'
        if field=='EMPLOYEE SALARY' then call bump names,'FINANCIAL_CONTEXT'
      end
      otherwise nop
    end
  end
  return

::routine contextualScopes
  use strict arg names,data
  /* Keep extracted fields together across newlines. Split at sentence endings,
     preserving decimal points, initials and common title abbreviations. */
  first=1; at=1; n=data~length
  do while at<=n
    stop=data~verify('.!?;', 'M', at)
    if stop=0 then leave
    at=stop+1
    ch=data~substr(stop,1)
    if ch=='.' then do
      if stop<n then if (' '||'09 0a 0d'x)~pos(data~substr(stop+1,1))=0 then iterate
      prior=data~substr(first,stop-first)
      if prior~words>0 then do
        prior=prior~word(prior~words)~upper
        if prior~length=1 & prior~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ')=0 then iterate
      end
      if wordpos(prior,'MR MRS MS DR PROF ST JR SR VS ETC')>0 then iterate
    end
    call contextualClause names,data~substr(first,stop-first+1)
    first=stop+1
  end
  if first<=n then call contextualClause names,data~substr(first)
  return
::routine contextualClause
  use strict arg names,data
  norm=' '||data~upper~translate(' ', ',;:()[]<>"`!?./\=-_' || '27 09 0a 0d'x,' ')~space(1)||' '
  person = hasPhrase(norm, 'PATIENT|EMPLOYEE|SUBJECT|RESIDENT|MY|YOUR|HIS|HER|THEIR|HE|SHE|CHILD|TEENAGER|MINOR|INFANT|TODDLER|BOY|GIRL|DAUGHTER|SON|FATHER|MOTHER|HUSBAND|WIFE|CUSTOMER|CLIENT|PERSON|MR|MRS|MS|DR')
  clinical = hasPhrase(norm, 'DIAGNOSED|DIAGNOSIS|PRESCRIBED|PRESCRIPTION|UNDERGOING|TREATMENT|MEDICATION|INSULIN|CHEMOTHERAPY|MULTIPLE SCLEROSIS|DIABETES|CANCER|HIV|DEPRESSION|ASTHMA|DEMENTIA|SCHIZOPHRENIA|PARKINSON|EPILEPSY|PREGNANT|HOSPITALISED|BLOOD TEST|BLOOD PRESSURE|LAB RESULT|VACCINATION|SURGERY|OPERATION|THERAPIST|COUNSELLOR|BIOPSY|BLOOD GLUCOSE|HAEMOGLOBIN|HEMOGLOBIN|HBA1C|WARD|ADMITTED|DISCHARGED|ANTIDEPRESSANT|RADIOTHERAPY|ANTIBIOTICS|PALLIATIVE CARE|MRI SCAN|AUTISM|ADHD|BLOOD COUNT|TESTED POSITIVE|TESTED NEGATIVE|TEST RESULT|CHECK UP|FOLLOW UP APPOINTMENT|PHYSIOTHERAPY|DIALYSIS|PACEMAKER|IN REMISSION|MENTAL HEALTH|PSYCHIATRIST|ALLERGIC TO|MEDICAL LEAVE')
  minor = childAge(norm)
  person = person | namedEvent(data) | minor
  genetic = hasPhrase(norm, 'DNA|GENETIC TEST|GENETIC MUTATION|BRCA1|BRCA2|GENOME|GENETIC VARIANT|PATHOGENIC VARIANT|GENETIC SCREENING|GENETIC RESULT|GENE VARIANT|CARRIER STATUS|INHERITED MUTATION')
  if genetic & person & hasPhrase(norm, 'PATHOGENIC VARIANT|CARRIER STATUS|GENETIC RESULT|POSITIVE FOR|CARRIES|CARRIER OF|INHERITED MUTATION|TESTED POSITIVE|GENETIC SCREENING') then clinical=.true
  /* A possessive or treatment event suggests individual medical context. */
  if hasPhrase(norm, 'DOSE WAS INCREASED|DOSE WAS REDUCED|WAS DIAGNOSED|HAS BEEN DIAGNOSED|WAS PRESCRIBED') then person = .true
  if clinical then do
    if person then call bump names, 'MEDICAL_CONTEXT'
    else call bump names, 'MEDICAL_TOPIC'
  end
  if genetic then do
    if person | hasPhrase(norm,'GENETIC TEST|GENETIC MUTATION') then call bump names, 'GENETIC_CONTEXT'
    else call bump names, 'GENETIC_TOPIC'
  end
  if clinical & person & (minor | hasPhrase(norm,'CHILD|DAUGHTER|SON|INFANT|TODDLER|MINOR|TEENAGER|BOY|GIRL')) then call bump names,'CHILD_CONTEXT'
  if person & hasPhrase(norm, 'SALARY|BANK ACCOUNT|DEBT|BANKRUPT|MORTGAGE|INCOME|PENSION|CREDIT SCORE|ARREARS|OVERDRAFT|LOAN REPAYMENT|EARNINGS|BONUS|HOLDINGS|SHARES|PORTFOLIO') then call bump names, 'FINANCIAL_CONTEXT'
  if person & hasPhrase(norm, 'DISCIPLINARY|DISMISSED|FIRED|PERFORMANCE REVIEW|REDUNDANCY|SUSPENDED FROM WORK|SICK LEAVE|ABSENCE|GRIEVANCE|PROBATION|TERMINATED|WARNING LETTER|MISCONDUCT|UNPAID LEAVE|SACKED|OFF WORK|FINAL WARNING|GROSS MISCONDUCT|SALARY CUT|CONTRACT NOT RENEWED|CONTRACT WAS NOT RENEWED|PERFORMANCE IMPROVEMENT PLAN|PUT ON LEAVE|PLACED ON LEAVE|FIT NOTE|WORK CAPABILITY|EMPLOYMENT TERMINATED|NOTICE OF TERMINATION|MADE REDUNDANT|FAILED PROBATION|SUSPENDED WITHOUT PAY|RETURN TO WORK|UNFIT FOR WORK') then call bump names, 'EMPLOYMENT_CONTEXT'
  if person & hasPhrase(norm, 'CONVICTED|ARRESTED|CRIMINAL RECORD|LEGAL PRIVILEGE|PRISON SENTENCE|COURT HEARING|CHARGED WITH|BAIL|DIVORCE|CUSTODY|PROSECUTION|LAWSUIT|SOLICITOR|RESTRAINING ORDER|SENTENCED|PLEADED GUILTY|PLEADED NOT GUILTY|UNDER INVESTIGATION|REMANDED IN CUSTODY|CRIMINAL CHARGE|FOUND GUILTY|FOUND NOT GUILTY|COURT ORDER|POLICE CAUTION|UNDER ARREST|LEGAL PROCEEDINGS|WITNESS STATEMENT|CONDITIONAL DISCHARGE|PENDING TRIAL') then call bump names, 'LEGAL_CONTEXT'
  if person & hasPhrase(norm, 'MUSLIM|CHRISTIAN|JEWISH|RELIGION|GAY|LESBIAN|BISEXUAL|POLITICAL AFFILIATION|ETHNICITY|TRADE UNION|ATHEIST|HINDU|SIKH|BUDDHIST|SEXUAL ORIENTATION|UNION MEMBER|UNION MEMBERSHIP|POLITICAL PARTY MEMBER|RELIGIOUS BELIEF') then call bump names, 'SPECIAL_CONTEXT'
  if hasPhrase(norm, 'BORN IN|DATE OF BIRTH|LIVES AT|HOME ADDRESS|RESIDES AT|WARD BED|HOME POSTCODE') then call bump names, 'IDENTITY_CONTEXT'
  if person & hasPhrase(norm, 'GPS|LOCATION|LIVES AT|RESIDES AT|HOME ADDRESS') then call bump names, 'LOCATION_CONTEXT'
  if person & hasPhrase(norm,'WARD|BED NUMBER|STAYING AT|CURRENTLY AT|ROOM NUMBER|STAYED AT|CHECKED INTO') then call bump names,'LOCATION_CONTEXT'
  if person & hasPhrase(norm,'WARD|BED NUMBER|ROOM NUMBER|ONLY SURGEON|SOLE SURGEON|EMPLOYEE NUMBER|STAFF NUMBER') then call bump names,'IDENTITY_CONTEXT'
  return
::routine childAge
  use strict arg norm
  /* An explicit age of 0..17 is an indirect person cue. Age bands,
     durations and adult ages do not qualify. Never infer an identity. */
  do i=1 to norm~words
    v=norm~word(i)
    if \isDigits(v) | v~length>2 then iterate
    if v>=18 then iterate
    if i>1 then if wordpos(norm~word(i-1),'AGED AGE')>0 then return .true
    if norm~subWord(i+1,2)=='YEAR OLD' | norm~subWord(i+1,2)=='YEARS OLD' then return .true
  end
  return .false
::routine namedEvent
  use strict arg data
  /* Bounded surface grammar, not identity verification. Original case matters. */
  t=data~translate(' ', ',;:()[]<>"`!?./\=-_' || '27 09 0a 0d'x,' ')~space(1)~makeArray(' ')
  do i=1 to t~items-1
    w=t[i]; next=t[i+1]~upper
    if w~length<2 then iterate
    if w~left(1)~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ')>0 then iterate
    if w~substr(2)~verify('abcdefghijklmnopqrstuvwxyz')>0 then iterate
    if wordpos(w~upper,'THE THIS THAT EACH EVERY ANY MEDICAL GENETIC BANK FINANCIAL LEGAL INSULIN DNA CANCER SURGERY TREATMENT EMPLOYMENT BAIL PROBATION CUSTODY DIVORCE DEBT SALARY DIABETES ASTHMA DEMENTIA DEPRESSION EPILEPSY AUTISM ADHD HIV CHEMOTHERAPY RADIOTHERAPY DIALYSIS PHYSIOTHERAPY MEDICATION VACCINATION PREGNANCY THERAPY COUNSELLING HYPERTENSION ALLERGY RELIGION SENTENCED ARRESTED CONVICTED DISMISSED REDUNDANCY MISCONDUCT')>0 then iterate
    if wordpos(next,'HAS HAD WAS IS RECEIVED ATTENDED TAKES EARNED OWES LIVES WORKS S HER HIS TESTED UNDERWENT RETURNED STARTED STOPPED PLEADED LOST VISITED CHECKED STAYED CARRIES INHERITED PRESENTED SHOWED UNDERGOES REQUIRES NEEDS SUFFERS DEVELOPED REPORTED DISCLOSED FAILED FACES ENTERED ACCEPTED APPEARED RETURNED')>0 then return .true
  end
  return .false

::routine documentMarks
  use strict arg names,data
  /* Claimed document markings, not trusted classification or clearance.
     Match banners/explicit fields; do not infer from ordinary prose. */
  marks=.directory~new
  marks['OFFICIAL']='MARK_OFFICIAL'; marks['OFFICIAL SENSITIVE']='MARK_OFFICIAL_SENSITIVE'
  marks['SECRET']='MARK_SECRET'; marks['TOP SECRET']='MARK_TOP_SECRET'
  marks['CONFIDENTIAL']='MARK_CONFIDENTIAL'; marks['RESTRICTED']='MARK_RESTRICTED'
  marks['PROTECT']='MARK_LEGACY_PROTECT'; marks['PROTECTED']='MARK_PROTECTED'
  marks['NATO RESTRICTED']='MARK_NATO_RESTRICTED'; marks['NATO CONFIDENTIAL']='MARK_NATO_CONFIDENTIAL'
  marks['NATO SECRET']='MARK_NATO_SECRET'; marks['COSMIC TOP SECRET']='MARK_NATO_TOP_SECRET'
  marks['EU RESTRICTED']='MARK_EU_RESTRICTED'; marks['RESTREINT UE']='MARK_EU_RESTRICTED'
  marks['EU CONFIDENTIAL']='MARK_EU_CONFIDENTIAL'; marks['CONFIDENTIEL UE']='MARK_EU_CONFIDENTIAL'
  marks['EU SECRET']='MARK_EU_SECRET'; marks['SECRET UE']='MARK_EU_SECRET'
  marks['EU TOP SECRET']='MARK_EU_TOP_SECRET'; marks['TRES SECRET UE']='MARK_EU_TOP_SECRET'
  marks['CUI']='MARK_CUI'; marks['CONTROLLED UNCLASSIFIED INFORMATION']='MARK_CUI'
  marks['FOR OFFICIAL USE ONLY']='MARK_FOUO'; marks['FOUO']='MARK_FOUO'
  marks['OFFICIAL USE ONLY']='MARK_OFFICIAL_USE_ONLY'; marks['UK EYES ONLY']='MARK_UK_EYES_ONLY'
  marks['NOFORN']='MARK_NOFORN'; marks['NOT FOR PUBLIC RELEASE']='MARK_NOT_FOR_PUBLIC_RELEASE'
  marks['PROTECTED A']='MARK_PROTECTED_A'; marks['PROTECTED B']='MARK_PROTECTED_B'; marks['PROTECTED C']='MARK_PROTECTED_C'
  marks['SENSITIVE']='MARK_SENSITIVE'; marks['IN CONFIDENCE']='MARK_IN_CONFIDENCE'
  marks['UNCLASSIFIED']='MARK_UNCLASSIFIED'
  marks['UKEO']='MARK_UK_EYES_ONLY'; marks['AUSTEO']='MARK_AU_EYES_ONLY'; marks['AUSTRALIAN EYES ONLY']='MARK_AU_EYES_ONLY'
  marks['NZEO']='MARK_NZ_EYES_ONLY'; marks['NEW ZEALAND EYES ONLY']='MARK_NZ_EYES_ONLY'
  marks['CANEO']='MARK_CA_EYES_ONLY'; marks['CANADIAN EYES ONLY']='MARK_CA_EYES_ONLY'
  marks['USEO']='MARK_US_EYES_ONLY'; marks['US EYES ONLY']='MARK_US_EYES_ONLY'; marks['USA EYES ONLY']='MARK_US_EYES_ONLY'
  marks['FIVEYEO']='MARK_FIVE_EYES'; marks['FVEY']='MARK_FIVE_EYES'; marks['FIVE EYES ONLY']='MARK_FIVE_EYES'; marks['FIVE EYES']='MARK_FIVE_EYES'
  marks['ORCON']='MARK_ORCON'; marks['AGAO']='MARK_UNKNOWN'
  marks['US SECRET']='MARK_SECRET'; marks['USA SECRET']='MARK_SECRET'; marks['US TOP SECRET']='MARK_TOP_SECRET'; marks['USA TOP SECRET']='MARK_TOP_SECRET'
  marks['UK SECRET']='MARK_SECRET'; marks['UK TOP SECRET']='MARK_TOP_SECRET'; marks['UK OFFICIAL']='MARK_OFFICIAL'; marks['UK OFFICIAL SENSITIVE']='MARK_OFFICIAL_SENSITIVE'
  /* Representative ASCII national banners; no equivalence or clearance inferred. */
  marks['VS NUR FUER DEN DIENSTGEBRAUCH']='MARK_DE_RESTRICTED'; marks['VS VERTRAULICH']='MARK_DE_CONFIDENTIAL'; marks['GEHEIM']='MARK_DE_SECRET'; marks['STRENG GEHEIM']='MARK_DE_TOP_SECRET'
  marks['SECRET DEFENSE']='MARK_FR_SECRET_LEGACY'; marks['TRES SECRET DEFENSE']='MARK_FR_TOP_SECRET_LEGACY'; marks['TRES SECRET']='MARK_FR_TOP_SECRET'
  marks['RISERVATO']='MARK_IT_RESTRICTED'; marks['RISERVATISSIMO']='MARK_IT_CONFIDENTIAL'; marks['SEGRETO']='MARK_IT_SECRET'; marks['SEGRETISSIMO']='MARK_IT_TOP_SECRET'
  marks['RESERVADO']='MARK_ES_RESTRICTED_CANDIDATE'; marks['SECRETO']='MARK_ES_SECRET_CANDIDATE'
  do line over data~makeArray('0a'x)
    line=line~strip('T','0d'x)~strip
    if line=='' then iterate
    norm=line~upper~translate(' ', '-:/'||'09'x,' ')~space
    explicit=0
    do fieldPrefix over .array~of('SECURITY CLASSIFICATION ','CLASSIFICATION ','PROTECTIVE MARKING ')
      if norm~left(fieldPrefix~length)==fieldPrefix then do
        norm=norm~substr(fieldPrefix~length+1)~strip; explicit=1; leave
      end
    end
    /* Restrictive aliases anywhere as whole tokens; explanatory prose can
       produce a conservative candidate, never a permit. */
    padded=' '||norm~translate(' ', ',;()[]' ,' ')~space||' '
    do alias over .array~of('UKEO','UK EYES ONLY','AUSTEO','AUSTRALIAN EYES ONLY','NZEO','NEW ZEALAND EYES ONLY','CANEO','CANADIAN EYES ONLY','USEO','US EYES ONLY','USA EYES ONLY','FIVEYEO','FVEY','FIVE EYES ONLY','NOFORN','ORCON','AGAO')
      if hasPhrase(padded,alias) then call bump names,marks[alias]
    end
    if hasPhrase(padded,'REL TO|RELEASABLE TO|REL EU') then do
      /* REL requires trusted interpretation, even where FVEY is present. */
      call bump names,'MARK_REL_TO'
      if hasPhrase(padded,'REL TO USA FVEY|REL TO FVEY') then call bump names,'MARK_FIVE_EYES'
    end
    if marks~hasIndex(norm) then do
      call bump names,marks[norm]; iterate
    end
    /* Composite banners: exact recognised components, not free text.
       Unknown labelled classifications remain restrictive evidence. */
    if line~pos('//')>0 then do
      rest=line~upper~changeStr('//','|'); recognised=0; unknown=0
      do part over rest~makeArray('|')
        part=part~translate(' ','-:',' ')~space
        if marks~hasIndex(part) then do; call bump names,marks[part]; recognised=1; end
        else if part=='REL TO USA, FVEY' | part=='REL TO FVEY' then do; call bump names,'MARK_FIVE_EYES'; recognised=1; end
        else if part<>'' then unknown=1
      end
      if recognised & unknown then call bump names,'MARK_UNKNOWN'
      if recognised then iterate
    end
    /* Common dual-language EU banner and national handling caveats. */
    do tier over .array~of('TOP SECRET','SECRET','CONFIDENTIAL','RESTRICTED','OFFICIAL SENSITIVE','OFFICIAL','PROTECTED A','PROTECTED B','PROTECTED C','PROTECTED')
      if norm==tier then iterate
      do alias over .array~of('UKEO','UK EYES ONLY','AUSTEO','AUSTRALIAN EYES ONLY','NZEO','NEW ZEALAND EYES ONLY','CANEO','CANADIAN EYES ONLY','USEO','US EYES ONLY','USA EYES ONLY','FIVEYEO','FVEY','FIVE EYES ONLY','NOFORN')
        if norm==tier alias | norm=='UK' tier alias | norm=='US' tier alias then call bump names,marks[tier]
      end
    end
    if norm=='RESTREINT UE EU RESTRICTED' then call bump names,'MARK_EU_RESTRICTED'
    else if norm=='CONFIDENTIEL UE EU CONFIDENTIAL' then call bump names,'MARK_EU_CONFIDENTIAL'
    else if norm=='SECRET UE EU SECRET' then call bump names,'MARK_EU_SECRET'
    else if norm=='TRES SECRET UE EU TOP SECRET' then call bump names,'MARK_EU_TOP_SECRET'
    else if norm=='OFFICIAL SENSITIVE UK EYES ONLY' then do
      call bump names,'MARK_OFFICIAL_SENSITIVE'; call bump names,'MARK_UK_EYES_ONLY'
    end
    else if explicit then do
      if wordpos(norm,'UNCLASSIFIED PUBLIC GENERAL')=0 then call bump names,'MARK_UNKNOWN'
    end
  end

/* Public, candidate-only institutional vocabulary. Architecture Tom Dyer;
   implementation ChatGPT. Independently versioned; no access authority.
   Snapshot inherited from dev5 lexical vocabulary, not a statutory register. */
::class NelsonInstitutionalKnowledge public
::constant module_version '0.1-dev1'
::constant module_lastChanged '2026-12-12'
::method revision
  return 'nelson-institutions-20261212-r1'
::method records
  /* ID | country hint | long alias | exact-case alias | context-required alias.
     Country is an institutional affiliation, NEVER a handling permission. */
  rows=.array~new
  rows~append('AU.ASIO|AU|AUSTRALIAN SECURITY INTELLIGENCE ORGANISATION|ASIO|')
  rows~append('AU.ASIS|AU|AUSTRALIAN SECRET INTELLIGENCE SERVICE||ASIS')
  rows~append('AU.ASD|AU|AUSTRALIAN SIGNALS DIRECTORATE||ASD')
  rows~append('AU.AGO|AU|AUSTRALIAN GEOSPATIAL INTELLIGENCE ORGANISATION||AGO')
  rows~append('AU.DIO|AU|DEFENCE INTELLIGENCE ORGANISATION||DIO')
  rows~append('AU.ONI|AU|OFFICE OF NATIONAL INTELLIGENCE||ONI')
  rows~append('AU.ACIC|AU|AUSTRALIAN CRIMINAL INTELLIGENCE COMMISSION|ACIC|')
  rows~append('AU.AFP|AU|AUSTRALIAN FEDERAL POLICE||AFP')
  rows~append('AU.AUSTRAC|AU|AUSTRALIAN TRANSACTION REPORTS AND ANALYSIS CENTRE|AUSTRAC|')
  rows~append('AU.CIC-A|AU|COMBINED INTELLIGENCE CENTRE AUSTRALIA|CIC-A|')
  rows~append('US.CIA|US|CENTRAL INTELLIGENCE AGENCY||CIA')
  rows~append('US.NSA|US|NATIONAL SECURITY AGENCY||NSA')
  rows~append('US.NGA|US|NATIONAL GEOSPATIAL INTELLIGENCE AGENCY||NGA')
  rows~append('US.NRO|US|NATIONAL RECONNAISSANCE OFFICE||NRO')
  rows~append('US.DIA|US|DEFENSE INTELLIGENCE AGENCY||DIA')
  rows~append('US.FBI|US|FEDERAL BUREAU OF INVESTIGATION||FBI')
  rows~append('US.ODNI|US|OFFICE OF THE DIRECTOR OF NATIONAL INTELLIGENCE||ODNI')
  rows~append('GB.GCHQ|GB|GOVERNMENT COMMUNICATIONS HEADQUARTERS|GCHQ|')
  rows~append('GB.SIS|GB|SECRET INTELLIGENCE SERVICE|MI6|SIS')
  rows~append('GB.MI5|GB|MI5 SECURITY SERVICE|MI5|')
  rows~append('GB.DI|GB|||DI')
  rows~append('CA.CSIS|CA|CANADIAN SECURITY INTELLIGENCE SERVICE|CSIS|')
  rows~append('CA.CSE|CA|COMMUNICATIONS SECURITY ESTABLISHMENT||CSE')
  rows~append('NZ.NZSIS|NZ|NEW ZEALAND SECURITY INTELLIGENCE SERVICE|NZSIS|')
  rows~append('NZ.GCSB|NZ|GOVERNMENT COMMUNICATIONS SECURITY BUREAU|GCSB|')
  rows~append('UNRESOLVED.CIC||CIC ALIAS UNRESOLVED||CIC')
  return rows
::method match
  use strict arg data
  if \data~isA(.String) then return .array~new
  if data~length>262144 then return .array~new
  norm=' '||data~upper~translate(' ', ',;:()[]<>"`!?./\=-_'||'27 09 0a 0d'x,' ')~space||' '
  raw=' '||data~translate(' ', ',;:()[]<>"`!?./\=_'||'27 09 0a 0d'x,' ')~space||' '
  context=hasPhrase(norm,'INTELLIGENCE|NATIONAL SECURITY|GOVERNMENT AGENCY|DEFENCE AGENCY|DEFENSE AGENCY|CLASSIFIED BRIEFING')
  out=.array~new
  do row over self~records
    parse var row id '|' country '|' long '|' exact '|' qualified
    found=0
    if long<>'' & id\=='UNRESOLVED.CIC' then do
      if hasPhrase(norm,long) then do
        found=1
        /* Consume exact full names before shorter overlapping names. */
        norm=norm~changeStr(' '||long||' ','  ')
      end
    end
    if exact<>'' then found=found | hasPhrase(raw,exact)
    if qualified<>'' & context then found=found | hasPhrase(raw,qualified)
    if found then out~append(id)
  end
  return out~sort
