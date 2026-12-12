::class CliUiEditorProjection public
::method init
  expose editor renderer
  use strict arg editor, renderer
::method render
  expose editor renderer
  doc=editor~document; vp=editor~viewport
  renderer~beginFrame
  bodyRows=max(0,vp~rows-1)
  if bodyRows>0 then self~renderDocumentRows(doc,vp,bodyRows)
  lc=doc~cellLocation
  status=editor~status||"  "||lc[1]||":"||lc[2]
  renderer~drawText(vp~rows,1,.CliUiTextGeometry~clip(status,vp~cols),"status")
  if bodyRows=0 then renderer~setCursor(vp~rows,1,.false)
  else do
    row=max(1,min(bodyRows,lc[1]-vp~top+1))
    col=max(1,min(vp~cols,lc[2]-vp~left+1))
    renderer~setCursor(row,col)
  end
  renderer~endFrame
  return self
::method renderDocumentRows
  expose renderer
  use strict arg doc,vp,bodyRows
  offset=doc~lineOffset(vp~top)
  if offset=0 then return self
  range=doc~selection
  do screenRow=1 to bodyRows while offset<=doc~text~length+1
    sourceLine=doc~lineText(offset)
    self~renderSelectionRow(sourceLine,offset,range,vp,screenRow)
    offset+=sourceLine~length+1
  end
  return self
::method renderSelectionRow
  expose renderer
  use strict arg sourceLine,offset,range,vp,row
  first=max(0,range[1]-offset)
  last=min(sourceLine~length,range[2]-offset)
  if last<=first then do
    renderer~drawText(row,1,.CliUiTextGeometry~slice(sourceLine,vp~left,vp~cols),'default')
    return self
  end
  startCell=.CliUiTextGeometry~width(sourceLine~substr(1,first))+1
  endCell=startCell+.CliUiTextGeometry~width(sourceLine~substr(first+1,last-first))
  if endCell<=startCell then do
    renderer~drawText(row,1,.CliUiTextGeometry~slice(sourceLine,vp~left,vp~cols),'default')
    return self
  end
  right=vp~left+vp~cols
  self~drawRun(sourceLine,vp,row,vp~left,min(startCell,right),'default')
  self~drawRun(sourceLine,vp,row,max(startCell,vp~left),min(endCell,right),'selection')
  self~drawRun(sourceLine,vp,row,max(endCell,vp~left),right,'default')
  return self
::method drawRun
  expose renderer
  use strict arg sourceLine,vp,row,first,last,style
  if last<=first then return self
  shown=.CliUiTextGeometry~slice(sourceLine,first,last-first)
  if shown=='' then return self
  renderer~drawText(row,first-vp~left+1,shown,style)
  return self
::method renderRows
  expose renderer
  use strict arg lines,vp,screenRow,bodyRows
  do row=screenRow to bodyRows
    sourceRow=vp~top+row-1
    if sourceRow>lines~items then leave
    renderer~drawText(row,1,.CliUiTextGeometry~slice(lines[sourceRow],vp~left,vp~cols),"default")
  end
  return self
::requires 'CliUiTextGeometry.cls'
