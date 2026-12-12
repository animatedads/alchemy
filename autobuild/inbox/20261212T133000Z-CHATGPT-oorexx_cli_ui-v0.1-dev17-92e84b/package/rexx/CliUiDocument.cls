::class CliUiDocument public
::method init
  expose text caret anchor language modified revision
  use strict arg text = "", language = "plain"
  caret = text~length + 1
  anchor = caret
  modified = .false
  revision=0
::attribute revision get
::attribute text get
::attribute language get
::attribute modified get
::method markClean; expose modified; modified=.false; return self
::method lineColumn
  expose text caret
  before=text~substr(1,caret-1)
  return self~lineColumnFor(before,1,0)
::method lineColumnFor
  use strict arg remaining,line,last
  previous=0
  p=remaining~pos("0a"x)
  do while p>0
    previous=p
    line+=1
    p=remaining~pos("0a"x,p+1)
  end
  return .array~of(line,remaining~length-previous+1)
::method cellLocation
  expose text caret
  location=self~lineColumn
  length=location[2]-1
  start=caret-length
  return .array~of(location[1],.CliUiTextGeometry~width(text~substr(start,length))+1)
::method caret; expose caret; return caret
::method selection
  expose caret anchor
  a = anchor; b = caret
  if a > b then do; t=a; a=b; b=t; end
  return .array~of(a,b)
::method moveCaret
  expose text caret anchor
  use strict arg delta, extend = .false
  n = caret + delta
  if n < 1 then n = 1
  if n > text~length + 1 then n = text~length + 1
  return self~setCaret(n,extend)
::method moveScalar
  expose text caret
  use strict arg delta,extend=.false
  if \datatype(delta,'W') then raise syntax 93.900 array('Invalid scalar movement')
  position=caret
  do while delta<0 & position>1
    position=.CliUiTextGeometry~previousByte(text,position)
    delta+=1
  end
  do while delta>0 & position<=text~length
    decoded=.CliUiTextGeometry~decode(text,position)
    position+=decoded[2]
    delta-=1
  end
  return self~setCaret(position,extend)
::method setCaret
  expose text caret anchor
  use strict arg position, extend = .false
  if position < 1 then position = 1
  if position > text~length + 1 then position = text~length + 1
  caret = .CliUiTextGeometry~boundary(text,position)
  if \extend then anchor = caret
  return caret
::method replaceSelection
  expose text caret anchor modified revision
  use strict arg replacement
  range = self~selection; a=range[1]; b=range[2]
  updated=text~substr(1,a-1)||replacement||text~substr(b)
  if updated\==text then revision+=1
  text=updated
  caret = a + replacement~length
  anchor = caret
  modified = .true
  return self
::method insert; use strict arg s; return self~replaceSelection(s)
::method replacePrefix
  expose text caret anchor
  use strict arg length,replacement
  if \datatype(length,'W') then return .false
  if length<0 | length>=caret then return .false
  if caret\==anchor then return .false
  first=caret-length
  if .CliUiTextGeometry~boundary(text,first)\==first then return .false
  anchor=first
  self~replaceSelection(replacement)
  return .true
::method backspace
  expose text caret anchor
  if caret == anchor then do
    if caret<=1 then return self
    anchor=.CliUiTextGeometry~previousByte(text,caret)
  end
  return self~replaceSelection("")
::method delete
  expose text caret anchor
  if caret == anchor then do
    if caret>text~length then return self
    decoded=.CliUiTextGeometry~decode(text,caret)
    anchor=caret+decoded[2]
  end
  return self~replaceSelection("")
::method moveLine
  expose text
  use strict arg delta, extend=.false
  location=self~cellLocation
  targetLine=max(1,min(location[1]+delta,self~lineCount))
  targetStart=self~lineOffset(targetLine)
  targetOffset=.CliUiTextGeometry~byteAtCell(self~lineText(targetStart),location[2])-1
  return self~setCaret(targetStart+targetOffset,extend)
::method lineCount
  expose text
  return text~countStr("0a"x)+1
::method lineOffset
  expose text
  use strict arg targetLine
  if targetLine<1 then return 0
  offset=1
  do i=2 to targetLine
    separator=text~pos("0a"x,offset)
    if separator=0 then return 0
    offset=separator+1
  end
  return offset
::method lineText
  expose text
  use strict arg offset
  if offset<1 | offset>text~length+1 then return ''
  separator=text~pos("0a"x,offset)
  if separator=0 then return text~substr(offset)
  return text~substr(offset,separator-offset)
::method lineStart
  use strict arg lines,targetLine
  offset=1
  do i=1 to targetLine-1
    offset+=lines[i]~length+1
  end
  return offset
::method moveLineHome
  expose text caret
  use strict arg extend=.false
  prefix=text~substr(1,caret-1)
  separatorPosition=prefix~lastPos('0a'x)
  lineStart=1
  if separatorPosition>0 then lineStart=separatorPosition+1
  return self~setCaret(lineStart,extend)
::method moveLineEnd
  expose text caret
  use strict arg extend=.false
  separatorPosition=text~pos('0a'x,caret)
  lineEnd=text~length+1
  if separatorPosition>0 then lineEnd=separatorPosition
  return self~setCaret(lineEnd,extend)

::requires 'CliUiTextGeometry.cls'
