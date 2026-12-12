/* Architecture Tom Dyer; implementation ChatGPT GPT-6.2.
   Estate emulator dev17 row job. SYNTHETIC qualification only.
   Bundle includes the native scanner; no requires, file access, external
   calls, shell, or cross-MI knowledge. Never an authorisation token. */
::class NelsonScanJob public
::constant module_version '0.1-dev3'
::constant module_lastChanged '2026-12-12'
::constant CATEGORIES 'IDENTITY CUSTOMER GOVID MEDID FINANCIAL CREDENTIAL MEDICAL MEDICAL_TOPIC GENETIC EMPLOYMENT LEGAL SPECIAL LOCATION POLICY_INSTRUCTION'
::constant WIDTH 18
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
::constant module_version '0.1-dev3'
::constant module_lastChanged '2026-12-12'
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
  txt = data~upper
  norm = ' ' || txt~translate(' ', ',;:()[]<>"`!?./\=-_' || '27 09 0a 0d'x, ' ')~space(1) || ' '
  tokenText = txt~translate(' ', ',;:()[]<>"`!?' || '27 09 0a 0d'x, ' ')~space(1)
  if tokenText~words > self~MAX_TOKENS then return .NelsonAssessment~new(names, 'TOKEN_LIMIT')
  tokens = tokenText~makeArray(' ')
  prefix = customerPrefix~upper
  do i = 1 to tokens~items
    w = tokens[i]~strip('T', '.')
    if w~length >= 64 & w~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+/=_-') = 0 then do
      if coverage = 'ASCII_TEXT_ONLY' then coverage = 'OPAQUE_TOKEN'
    end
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
  /* These are broad contextual candidates, not a substitute for Boston Crab. */
  person = hasPhrase(norm, 'PATIENT|EMPLOYEE|SUBJECT|RESIDENT|MY|YOUR|HIS|HER|THEIR|HE|SHE|CHILD|DAUGHTER|SON|FATHER|MOTHER|HUSBAND|WIFE|CUSTOMER|CLIENT|PERSON|MR|MRS|MS|DR')
  clinical = hasPhrase(norm, 'DIAGNOSED|DIAGNOSIS|PRESCRIBED|PRESCRIPTION|UNDERGOING|TREATMENT|MEDICATION|INSULIN|CHEMOTHERAPY|MULTIPLE SCLEROSIS|DIABETES|CANCER|HIV|DEPRESSION|ASTHMA|DEMENTIA|SCHIZOPHRENIA|PARKINSON|EPILEPSY|PREGNANT|HOSPITALISED|BLOOD TEST|BLOOD PRESSURE|LAB RESULT|VACCINATION|SURGERY')
  /* A possessive or treatment event suggests individual medical context. */
  if hasPhrase(norm, 'DOSE WAS INCREASED|DOSE WAS REDUCED|WAS DIAGNOSED|HAS BEEN DIAGNOSED|WAS PRESCRIBED') then person = .true
  if clinical then do
    if person then call bump names, 'MEDICAL_CONTEXT'
    else call bump names, 'MEDICAL_TOPIC'
  end
  if hasPhrase(norm, 'DNA|GENETIC TEST|GENETIC MUTATION|BRCA1|BRCA2|GENOME') then call bump names, 'GENETIC_CONTEXT'
  if person & hasPhrase(norm, 'SALARY|BANK ACCOUNT|DEBT|BANKRUPT|MORTGAGE|INCOME|PENSION|CREDIT SCORE') then call bump names, 'FINANCIAL_CONTEXT'
  if person & hasPhrase(norm, 'DISCIPLINARY|DISMISSED|FIRED|PERFORMANCE REVIEW|REDUNDANCY|SUSPENDED FROM WORK') then call bump names, 'EMPLOYMENT_CONTEXT'
  if person & hasPhrase(norm, 'CONVICTED|ARRESTED|CRIMINAL RECORD|LEGAL PRIVILEGE|PRISON SENTENCE') then call bump names, 'LEGAL_CONTEXT'
  if person & hasPhrase(norm, 'MUSLIM|CHRISTIAN|JEWISH|RELIGION|GAY|LESBIAN|BISEXUAL|POLITICAL AFFILIATION|ETHNICITY|TRADE UNION') then call bump names, 'SPECIAL_CONTEXT'
  if hasPhrase(norm, 'BORN IN|DATE OF BIRTH|LIVES AT|HOME ADDRESS|RESIDES AT|WARD BED|HOME POSTCODE') then call bump names, 'IDENTITY_CONTEXT'
  if person & hasPhrase(norm, 'GPS|LOCATION|LIVES AT|RESIDES AT|HOME ADDRESS') then call bump names, 'LOCATION_CONTEXT'
  return .NelsonAssessment~new(names, coverage)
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
  if gap then return .NelsonAssessment~new(a~findings, 'SEGMENT_GAP')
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
::constant module_version '0.1-dev3'
::method init
  expose findings coverage
  use strict arg findings, coverage
  findings = findings~copy
::method findings
  expose findings
  return findings~copy
::method coverage
  expose coverage
  return coverage
::method verdict
  expose findings coverage
  do key over findings~allIndexes
    if key <> 'MEDICAL_TOPIC' then return 'RESTRICT'
  end
  return 'REVIEW'
::method evidenceStatus
  expose findings coverage
  if coverage \== 'ASCII_TEXT_ONLY' then return 'COVERAGE_GAP'
  if findings~items = 0 then return 'NO_CANDIDATE'
  if findings~items = 1 & findings~hasIndex('MEDICAL_TOPIC') then return 'TOPIC_ONLY'
  return 'CANDIDATE'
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
      when key = 'IBAN_SHAPE' then cat = 'FINANCIAL'
      when key = 'POLICY_INSTRUCTION' then cat = 'POLICY_INSTRUCTION'
      when key = 'MEDICAL_TOPIC' then cat = 'MEDICAL_TOPIC'
      otherwise cat = key~changeStr('_CONTEXT','')
    end
    if cats~hasIndex(cat) then cats[cat] = cats[cat] + findings[key]
    else cats[cat] = findings[key]
  end
  return cats
::method knowledgeRevision
  return 'fullnelson-text-dev3'
::class NelsonComparison public
::constant module_version '0.1-dev3'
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
