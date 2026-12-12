::class CliUiAnsiRenderer public
::method init
  expose handle rows cols
  use strict arg inputFd=0,outputFd=1,rows=24,cols=80
  handle=CliUiAnsiOpen(inputFd,outputFd)
  if handle=.nil then raise syntax 93.900 array ('ANSI renderer could not be opened')
  self~resize(rows,cols)
::method close
  expose handle
  if handle<>.nil then call CliUiAnsiClose handle
  handle=.nil
  return self
::method uninit; self~close
::method resize
  expose handle rows cols
  use strict arg newRows,newCols
  self~check(CliUiAnsiResize(handle,newRows,newCols))
  rows=newRows; cols=newCols
  return .CliUiSemanticEvent~new('Resize','terminal','','rowsxcols',rows||'x'||cols)
::method beginFrame; expose handle; self~check(CliUiAnsiBeginFrame(handle)); return self
::method drawText
  expose handle
  use strict arg row,col,text,style='default'
  self~check(CliUiAnsiDrawText(handle,row,col,text,self~styleNumber(style)))
  return self
::method setCursor
  expose handle
  use strict arg row,col,visible=.true
  self~check(CliUiAnsiSetCursor(handle,row,col,visible))
  return self
::method endFrame; expose handle; self~check(CliUiAnsiEndFrame(handle)); return self
::method pollKey
  expose handle
  use strict arg timeoutMs=0
  return CliUiAnsiPollKey(handle,timeoutMs)
::method keyText
  use strict arg key
  if key=.nil then return ''
  if key[1]<>'TEXT' then return ''
  return .CliUiTextGeometry~encode(key[3])
::method check
  use strict arg statusCode
  if statusCode<>0 then raise syntax 93.900 array ('ANSI renderer operation failed:' statusCode)
  return self
::method styleNumber
  use strict arg style
  select
    when style='keyword' then return 1
    when style='string' then return 2
    when style='comment' then return 3
    when style='number' then return 4
    when style='type' then return 5
    when style='symbol' then return 6
    when style='error' then return 7
    when style='selection' then return 8
    when style='status' then return 9
    otherwise return 0
  end

::requires 'CliUiSemantic.cls'
::requires 'cliui_oorexx' LIBRARY

::requires 'CliUiTextGeometry.cls'
