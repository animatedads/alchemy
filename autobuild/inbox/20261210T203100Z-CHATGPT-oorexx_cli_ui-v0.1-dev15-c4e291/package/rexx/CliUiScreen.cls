::class CliUiFormProjection public
::method init
  expose renderer
  use strict arg renderer
::method render
  expose renderer
  use strict arg model,startRow=1,width=80,height=.nil
  if height==.nil then height=model~count+1
  if height<1 then return startRow
  renderer~drawText(startRow,1,self~clip(model~title,width),'status')
  fieldRows=height-1
  if fieldRows<1 then return startRow+1
  first=1
  if model~focusIndex>fieldRows then first=model~focusIndex-fieldRows+1
  last=min(model~count,first+fieldRows-1)
  labelWidth=self~labelWidth(model~fields,first,0,last)
  if labelWidth>20 then labelWidth=20
  if labelWidth>width%2 then labelWidth=width%2
  return self~renderFields(model,first,startRow+1,labelWidth,width,last)
::method renderFields
  expose renderer
  use strict arg model,index,row,labelWidth,width,last=.nil
  if last==.nil then last=model~count
  do i=index to min(last,model~count)
    field=model~field(i)
    label=self~pad(self~clip(field~label,labelWidth),labelWidth)||' : '
    valueWidth=width-.CliUiTextGeometry~width(label)
    if valueWidth<1 then valueWidth=1
    marker=''
    if field~kind='selection' then marker=' v'
    value=self~clip(field~value||marker,valueWidth)
    style='default'
    if i=model~focusIndex then style='selection'
    renderer~drawText(row,1,self~clip(label||value,width),style)
    row+=1
  end
  return row
::method labelWidth
  use strict arg fields,index,current,last=.nil
  if last==.nil then last=fields~items
  do i=index to min(last,fields~items)
    size=.CliUiTextGeometry~width(fields[i]~label)
    if size>current then current=size
  end
  return current
::method clip
  use strict arg text,width
  return .CliUiTextGeometry~markedClip(text,width)
::method pad
  use strict arg text,width
  cells=.CliUiTextGeometry~width(text)
  if cells>=width then return text
  return text||(' '~copies(width-cells))

::class CliUiScreenModel public
::method init
  expose title navigation table detail form prompt status focus
  use strict arg title=''
  navigation=.array~new; table=.nil; detail=.nil; form=.nil; prompt=.nil; status=''; focus='content'
::attribute title
::attribute navigation
::attribute table
::attribute detail
::attribute form
::attribute prompt
::attribute status
::attribute focus

::class CliUiScreenProjection public
::method init
  expose target
  use strict arg target
::method render
  expose target
  use strict arg model,rows=24,cols=80
  renderer=.CliUiBoundedRenderer~new(target,rows,cols,2)
  renderer~beginFrame
  renderer~drawText(1,1,self~clip(model~title,cols),'status')
  nav=self~join(model~navigation,' | ')
  if rows>=2 then renderer~drawText(2,1,self~clip(nav,cols),'default')
  contentTop=4
  footerTop=rows-1
  available=footerTop-contentTop
  if available<0 then available=0
  hasTable=model~table<>.nil
  hasDetail=model~detail<>.nil
  hasForm=model~form<>.nil
  regions=0
  if hasTable then regions=regions+1
  if hasDetail then regions=regions+1
  if hasForm then regions=regions+1
  if regions>0 then do
    if available>0 then do
    base=available%regions
    extra=available//regions
    if hasTable then do
      height=base
      if extra>0 then do; height=height+1; extra=extra-1; end
      if height>0 then do
        renderer~region(contentTop,contentTop+height-1)
        if height>1 then model~table~viewport(model~table~viewportTop,height-1)
        .CliUiTableProjection~new(renderer)~render(model~table,contentTop,height-1)
      end
      contentTop=contentTop+height
    end
    if hasDetail then do
      height=base
      if extra>0 then do; height=height+1; extra=extra-1; end
      if height>0 then do
        renderer~region(contentTop,contentTop+height-1)
        .CliUiDetailProjection~new(renderer)~render(model~detail,contentTop)
      end
      contentTop=contentTop+height
    end
    if hasForm then do
      height=base
      if extra>0 then height=height+1
      if height>0 then do
        renderer~region(contentTop,contentTop+height-1)
        .CliUiFormProjection~new(renderer)~render(model~form,contentTop,cols,height)
      end
    end
  end
  end
  if rows>=2 then renderer~drawFooter(rows-1,1,self~clip(model~status,cols),'status')
  if model~prompt<>.nil then .CliUiPromptProjection~new(renderer)~renderFooter(model~prompt,rows,cols)
  else renderer~setCursor(rows,1,.false)
  renderer~endFrame
  return self
::method clip
  use strict arg text,width
  return .CliUiTextGeometry~markedClip(text,width)
::method join
  use strict arg items,separator
  return self~joinAt(items,separator,1,'')
::method joinAt
  use strict arg items,separator,index,result
  if index>items~items then return result
  next=items[index]
  if result<>'' then next=separator||next
  return self~joinAt(items,separator,index+1,result||next)

::requires 'CliUiProjection.cls'

::requires 'CliUiBoundedRenderer.cls'

::requires 'CliUiTextGeometry.cls'
