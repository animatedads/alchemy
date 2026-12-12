/* Architecture: Tom Dyer. Alchemy API review: ChatGPT. */
::class ApiReview public
::method init
  self~state = '0 0 0 0 0'
::attribute state get
  expose same changed lhs rhs invalid
  return same changed lhs rhs invalid
::attribute state set
  expose same changed lhs rhs invalid
  use strict arg s
  if words(s) \= 5 then raise syntax 93.900 array('REVIEW_STATE')
  do i=1 to 5
    n=word(s,i)
    if verify(n,'0123456789') > 0 | length(n)>18 then raise syntax 93.900 array('REVIEW_COUNT')
  end
  if space(s) \== s then raise syntax 93.900 array("REVIEW_STATE")
  parse var s same changed lhs rhs invalid
::method effects
  use strict arg request
  return 'NONE'
::method handle
  expose same changed lhs rhs invalid
  numeric digits 20
  use strict arg request, world
  if request == 'SUMMARY' then return 'TOTAL' self~state
  if max(same,changed,lhs,rhs,invalid)>=999999999999999999 then return "FULL"
  parse upper var request op a b extra
  if op \== 'PAIR' | extra \== '' | (a == '-' & b == '-') | ,
     \self~digest(a) | \self~digest(b) then do
    invalid += 1
    return 'INVALID'
  end
  select
    when a == '-' then do
      rhs += 1
      return 'RIGHT_ONLY'
    end
    when b == '-' then do
      lhs += 1
      return 'LEFT_ONLY'
    end
    when a == b then do
      same += 1
      return 'SAME'
    end
    otherwise
      changed += 1
      return 'CHANGED'
  end
::method digest private
  use strict arg v
  return v == '-' | (length(v)==64 & verify(v,'0123456789ABCDEF')==0)
