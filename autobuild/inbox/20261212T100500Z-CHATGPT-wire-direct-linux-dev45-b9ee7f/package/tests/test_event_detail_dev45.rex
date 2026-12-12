/* Executable collection ingress contract; no server or GUI dependency. */
model = .WireApplicationModel~new
controller = .WireApplicationController~new(model)
port = .WireRendererEventPort~new(controller, model)
call check port~captureRange('messages',0,1) \== .nil, 'small window'
call check port~captureRange('messages','18446744073709551615',512) \== .nil, 'maximum ABI offset'
call check port~captureRange('messages','18446744073709551616',1) == .nil, 'offset overflow'
call check port~captureRange('messages',-1,1) == .nil, 'negative offset'
call check port~captureRange('messages',0,0) == .nil, 'empty count'
call check port~captureRange('messages',0,513) == .nil, 'oversize count'
call check port~captureRange('messages','1e3',1) == .nil, 'nondecimal offset'
call check port~captureRange('messages',.nil,1) == .nil, 'nil offset'
call check port~captureRange('messages',.array~new,1) == .nil, 'object offset'
d = .table~new; d['start']=0; d['count']=513
call check port~captureNative('messages','RangeRequested',d) == .nil, 'native entry cannot bypass count bound'
call check port~capture('messages','RangeRequested',d) == .nil, 'generic entry cannot bypass count bound'
d['count']=100; d['rowOrdinal']=1
call check port~capture('messages','RangeRequested',d) == .nil, 'no extra range authority'
d~remove('rowOrdinal')
e = port~capture('messages','RangeRequested',d)
call check e \== .nil, 'valid direct capture'
d['count']=1
call check e~context['count'] == 100, 'immutable captured demand'
d = .table~new; d['rowOrdinal']=7
call check port~captureNative('messages','SelectionChanged',d) == .nil, 'native ordinal rejected'
d~remove('rowOrdinal'); d['identity']=''
call check port~captureNative('messages','SelectionChanged',d) == .nil, 'empty identity rejected'
d['identity']='INBOX|4242|8738'; d['rowOrdinal']=7
call check port~capture('messages','SelectionChanged',d) == .nil, 'ordinal with identity rejected'
d~remove('rowOrdinal')
e=port~captureNative('messages','SelectionChanged',d)
call check e~context['identity'] == 'INBOX|4242|8738', 'stable identity preserved'
call check port~capture('messages','Click',.array~new) == .nil, 'non-map context rejected'
say 'PASS collection ingress: 19 executable checks; decimal bounds, stable identity, no ordinal, immutable capture'
exit 0
check: procedure
  use strict arg ok,label
  if \ok then do; say 'FAIL' label; exit 1; end
  return
::requires 'WireApplicationModel.cls'
::requires 'WireApplicationController.cls'
::requires 'WireRendererEventPort.cls'
