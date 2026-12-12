/* Execute Builder, runtime binding and language-block paths, not source scans. */
ws = .WireBuilderSession~new
ws~selectElement('greet')~selectEvent('Click')
draft = ws~newBehaviourDraft('X', 'on_greet_Click')
source = '::method on_greet_Click' || '0a'x || '  use strict arg event' || '0a'x
ws~acceptEditorSource(draft, source)
spec = ws~commitBehaviourDraft('b1', draft)
call check spec~metadata~isA(.MapCollection), 'concrete Builder metadata'
call check spec~metadata['wire.behaviour.source'] == source, 'exact edited source'
call check spec~metadata['wire.behaviour.method'] == 'on_greet_Click', 'exact method'
call check ws~bindingSpecs~items == 1, 'commit records exactly once'
manual = ws~bindBehaviour('b2', 'X', 'on_greet_Click')
call check manual~metadata~items == 0, 'independent metadata per binding'
call check rejectedCommit(ws, 'b2', draft), 'duplicate editor id rejected'
ws~selectElement('other')~selectEvent('Click')
call check rejectedCommit(ws, 'b3', draft), 'stale draft rejected'
call check ws~bindingSpecs~items == 2, 'failed commits leave specs unchanged'
registry = .WireBehaviourRegistry~new
handler = .FixtureBehaviour~new
registry~register('X', handler)
binding = .WireBindingCompiler~new(registry)~compile(spec)
call check binding~metadata['wire.behaviour.source'] == source, 'metadata survives compile'
model = .WireApplicationModel~new
model~addBinding(binding)
event = .WireApplicationEvent~new('greet','Click')
results = .WireApplicationController~new(model)~dispatch(event)
call check results~items == 1 & results[1] == 'handled', 'compiled binding dispatch'
call check handler~calls == 1, 'commit did not execute draft'
plain = .WireBinding~new('plain','greet','Click',handler,'on_greet_Click')
plain~metadata['test'] = 'ok'
call check plain~metadata['test'] == 'ok', 'runtime metadata mutable'
call check \binding~metadata~hasIndex('test'), 'runtime defaults independent'
bridge = .FixtureBridge~new
block = .WireLanguageBlock~new('fixture','source',bridge)
call check block~dispatch(event) == 'returned', 'language block return'
call check bridge~seen == event, 'live event survives language boundary'
say 'PASS 15 executable Builder, binding and language block checks'
exit 0

check: procedure
  use strict arg ok,label
  if \ok then do
    say 'FAIL' label
    exit 1
  end
return

rejectedCommit: procedure
  use strict arg session,id,draft
  signal on syntax name rejected
  session~commitBehaviourDraft(id,draft)
  return .false
rejected:
  return .true

::class FixtureBehaviour
::method init
  expose calls
  calls = 0
::attribute calls get
::method on_greet_Click
  expose calls
  use strict arg event
  calls += 1
  return 'handled'

::class FixtureBridge
::attribute seen get
::method executeBlock
  expose seen
  use strict arg language,source,variables
  if language \== 'fixture' | source \== 'source' then return 'bad'
  seen = variables['event']
  return 'returned'

::requires '../rexx/WireBuilderSession.cls'
::requires '../rexx/WireBindingCompiler.cls'
::requires '../rexx/WireBehaviourRegistry.cls'
::requires '../rexx/WireApplicationModel.cls'
::requires '../rexx/WireApplicationController.cls'
::requires '../rexx/WireApplicationEvent.cls'
::requires '../rexx/WireLanguageBlock.cls'
