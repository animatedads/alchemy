/* Verify failed loads propagate their original syntax condition. */
use strict arg fixture
do i = 1 to 200
  if \rejects(fixture) then exit 1
end
profile = .PhonomAccentProfile~new(fixture||'.valid','test','T D')
if profile~id \== 'test-profile' then exit 1
say 'PHONOM_PROFILE_CLEANUP_PASS'
exit 0
rejects: procedure
  use strict arg fixture
  signal on syntax name expected
  profile = .PhonomAccentProfile~new(fixture,'test','T D')
  return .false
expected:
  return condition('C') == 'SYNTAX'
::requires 'PhonomAccentProfile.cls'
