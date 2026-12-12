/* Public synthetic step-fold qualification. No real speech or identity data. */
::class EmphasisFold public
::method init
  expose lines rows
  use strict arg data,rows
  lines=.array~new
  do l over data~makeArray('0a'x)
    l=l~strip
    if l\=='' then lines~append(l)
  end
::method steps
  expose lines rows
  return (lines~items+rows-1)%rows
::method zero
  return '0 0'
::method add
  use strict arg a,b
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2))
::method compute
  expose lines rows
  use strict arg k
  a=.C~new('battle');b=.C~new('betrothal')
  planner=.ConceptEmphasis~new(.Store~new(a,b),.array~of(.array~of(a,'INFORMATION','qualify',.6),.array~of(b,'INFORMATION','acknowledge',.3)))
  n=0;gain=0
  do i=(k-1)*rows+1 to min(k*rows,lines~items)
    parse value lines[i] with name role confirmed
    if name=='battle' then c=a
    else if name=='betrothal' then c=b
    else c=.nil
    r=planner~plan(.Path~new(.Event~new(.Obs~new(c))),.array~of(.array~of(0,400,confirmed,'INFORMATION',c,240)),.Role~new(role))
    n+=r~items
    if r~items=1 then gain+=trunc(r[1]['gain']*100)
  end
  return n gain
::method report
  use strict arg v
  return 'cues='word(v,1) 'gainCent='word(v,2)
::class C public
::attribute id get
::method init
  expose id
  use strict arg id
::class Store public
::method init
  expose a b
  use strict arg a,b
::method concept
  expose a b
  use strict arg id
  if id=='battle' then return a
  if id=='betrothal' then return b
  return .nil
::class Obs public
::attribute concept get
::method init
  expose concept
  use strict arg concept
::class Event public
::attribute observation get
::method init
  expose observation
  use strict arg observation
::method wordStartMs
  return 0
::method endMs
  return 400
::class Path public
::method init
  expose e
  use strict arg e
::method words
  expose e
  return .array~of(e)
::class Role public
::method init
  expose role
  use strict arg role
::method roleAt
  expose role
  use strict arg t
  if role=='partial' then do
    if t<200 then return 'self'
    return 'other'
  end
  return role
::requires 'ConceptEmphasis.cls'
