/* Architecture: Tom Dyer. Implementation: ChatGPT. Offline inventory evidence only. */
::class UsbInventoryAuditJob public
::method module_version class
  return '0.1-dev2'
::method module_lastChanged class
  return '2026-12-18'
::method init
  expose records rows
  use strict arg data,rows
  if \rows~datatype('W') then raise syntax 88.900 array('invalid rows')
  if rows<1 | rows>10000 then raise syntax 88.900 array('invalid rows')
  records=.array~new
  do line over data~makeArray('0a'x)
    /* Accept CRLF exports and ignore whitespace-only separator lines. */
    if line~right(1)=='0d'x then line=line~left(line~length-1)
    if translate(line,' ','09'x)~strip == '' then iterate
    records~append(line)
  end
::method steps
  expose records rows
  return (records~items+rows-1)%rows
::method zero
  return 0
::method add
  use strict arg a,b
  return a+b
::method compute
  expose records rows
  use strict arg k
  if \k~datatype('W') then raise syntax 88.900 array('invalid step')
  if k<1 | k>self~steps then raise syntax 88.900 array('invalid step')
  rejected=0
  do i=(k-1)*rows+1 to min(k*rows,records~items)
    if \self~matches(records[i]) then rejected+=1
  end
  return rejected
::method report
  use strict arg n
  return 'inventory-rejected='||n
::method matches private
  use strict arg record
  if record~length>512 then return .false
  if record~words<>2 then return .false
  expected=self~inventory(record~word(1))
  observed=self~inventory(record~word(2))
  if expected==.nil | observed==.nil then return .false
  if expected~items<>observed~items then return .false
  do key over expected
    if \observed~hasIndex(key) then return .false
    if expected[key]<>observed[key] then return .false
  end
  return .true
::method inventory private
  use strict arg input
  counts=.directory~new
  if input=='-' then return counts
  if input~left(1)==',' | input~right(1)==',' | input~pos(',,')>0 then return .nil
  do code over input~makeArray(',')
    if code~length<>2 then return .nil
    if \code~datatype('X') then return .nil
    key=code~upper
    if counts~hasIndex(key) then counts[key]+=1
    else counts[key]=1
  end
  return counts
