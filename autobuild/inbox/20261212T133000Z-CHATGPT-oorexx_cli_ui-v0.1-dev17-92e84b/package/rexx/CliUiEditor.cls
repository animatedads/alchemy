::class CliUiEditor public
::method init
  expose document syntax completion viewport path status completionItems completionIndex completionText completionCaret completionRange completionDocument completionRevision
  use strict arg document, syntax, completion, viewport
  path=""; status="Ready"; completionItems=.array~new; completionIndex=0
  completionText=''; completionCaret=0; completionRange=.array~of(0,0)
  completionDocument=.nil; completionRevision=0
::attribute document get
::attribute viewport get
::attribute status get
::attribute path get
::method open
  expose document path status completionItems completionIndex completionDocument viewport
  use strict arg file, language=""
  s=.stream~new(file); s~open('read'); text=s~charin(,s~chars); s~close
  if language="" then language=self~languageFor(file)
  document=.CliUiDocument~new(text,language); path=file; status="Opened "||file
  completionItems=.array~new; completionIndex=0; completionDocument=.nil
  viewport~top=1; viewport~left=1
  self~ensureCaretVisible
  return self
::method save
  expose document path status
  use strict arg file=""
  if file="" then file=path
  if file="" then raise syntax 88.900 array('No editor path')
  s=.stream~new(file); s~open('write replace'); s~charout(document~text); s~close
  document~markClean; path=file; status="Saved "||file; return self
::method languageFor
  use strict arg file
  p=file~lastPos('.'); if p=0 then return 'plain'; e=file~substr(p+1)~lower
  if e='rex' | e='cls' then return 'oorexx'
  if e='py' then return 'python'
  if e='json' then return 'json'
  return 'plain'
::method spans; expose document syntax; return syntax~spans(document~language,document~text)
::method requestCompletion
  expose document completion completionItems completionIndex status completionText completionCaret completionRange completionDocument completionRevision
  completionDocument=document
  completionRevision=document~revision
  completionText=document~text
  completionCaret=document~caret
  completionRange=document~selection
  completionItems=completion~complete(document~language,completionText,completionCaret,.directory~new)
  if completionItems~items>0 then completionIndex=1; else completionIndex=0
  status=completionItems~items||' completions'; return completionItems
::method completionNext
  expose completionItems completionIndex
  if completionItems~items=0 then return .nil
  completionIndex=(completionIndex//completionItems~items)+1; return completionItems[completionIndex]
::method acceptCompletion
  expose document completionItems completionIndex status completionText completionCaret completionRange completionDocument completionRevision
  if completionIndex=0 then return .false
  item=completionItems[completionIndex]
  completionItems=.array~new; completionIndex=0
  currentRange=document~selection
  if document\==completionDocument | document~revision\==completionRevision then do
    status='Completion expired'
    return .false
  end
  if document~text\==completionText | document~caret\==completionCaret then do
    status='Completion expired'
    return .false
  end
  if currentRange[1]\==completionRange[1] | currentRange[2]\==completionRange[2] then do
    status='Completion expired'
    return .false
  end
  if \document~replacePrefix(item~prefixLength,item~insertText) then do
    status='Completion range invalid'
    return .false
  end
  status='Completed '||item~label
  return .true
::method resize
  expose viewport
  use strict arg rows,cols
  viewport~rows=rows; viewport~cols=cols; return self
::method ensureCaretVisible
  expose document viewport
  lc=document~cellLocation
  line=lc[1]; col=lc[2]
  bodyRows=max(1,viewport~rows-1)
  if line<viewport~top then viewport~top=line
  if line>=viewport~top+bodyRows then viewport~top=line-bodyRows+1
  if col<viewport~left then viewport~left=col
  if col>=viewport~left+viewport~cols then viewport~left=col-viewport~cols+1
  if viewport~top<1 then viewport~top=1
  if viewport~left<1 then viewport~left=1
  return self
