/* Consume authoritative Source Editor candidates without creating copies. */
use arg sourcePath
doc=.SourceDocument~new(sourcePath)
provider=.SourceCompletionProvider~new
candidates=provider~completeDocument(doc,'', '')
if candidates~items<2 then raise syntax 93.900 array('Source Editor produced too few candidates')
presentation=.CliUiCompletionPresentation~new(candidates)
if presentation~count<>candidates~items then raise syntax 93.900 array('Candidate count differs')
first=candidates[1]
if presentation~candidate(1)\==first then raise syntax 93.900 array('Not the original candidate')
if \first~isA(.SourceCompletionCandidate) then raise syntax 93.900 array('Not a Source Editor object')
if \presentation~select(1) then raise syntax 93.900 array('Cannot select candidate')
if presentation~current~label<>first~label then raise syntax 93.900 array('Label differs')
reordered=.array~of(candidates[2],first)
presentation~preserveSelection(reordered)
if presentation~selected<>2 then raise syntax 93.900 array('Selection not preserved')
if presentation~current\==first then raise syntax 93.900 array('Identity lost')
say 'PASS Source Editor dev9 native completion candidate presentation'
::requires 'SourceEditor.cls'
::requires 'CliUiCompletionPresentation.cls'
