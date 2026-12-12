root=.RcNode~new('app','Application')~assignUid('root')
dlg=.RcNode~new('IDD_TEST','Dialog')~assignUid('root/dialog')
btn=.RcNode~new('IDOK','Button')~assignUid('root/dialog/ok')
root~append(dlg); dlg~append(btn)
h=.RcCountingHandler~new
root~registerHandler('saveHandler',h)
btn~bind('click','saveHandler')
w=.RcRendererProjection~snapshot(root,'windows')
u=.RcRendererProjection~snapshot(root,'wire')
if w['schema']<>u['schema'] then exit 1
if .json~toJson(w['root'])<>.json~toJson(u['root']) then exit 2
ignored=.RcRendererProjection~dispatch(root,'root/dialog/ok','click',.nil)
if h~count<>1 then exit 3
ignored=btn~onClick
if h~count<>2 then exit 4
restored=.RcTreeFactory~fromData(.json~fromJson(.json~toJson(u['root'])))
if \restored~findUid('root/dialog/ok')~hasMethod('onClick') then exit 5
say 'PASS renderer-neutral same tree, Windows/Wire snapshots, dispatch, native method, restore'
::requires 'RcRendererProjection.cls'
