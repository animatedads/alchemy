/* BundySlam non-effectful physical-card / statement audit. */
parse arg cmd path profile
if cmd == '' | path == '' | cmd \== 'audit' then do
  say 'Usage: rexx bin/bundyslam.rex audit PATH [MVS-3.8J|zOS-modern]'
  exit 2
end
if profile == '' then profile = 'MVS-3.8J'
deck = .BundySlam~new(profile, path)
deck~loadFile(path)
deck~finish
if deck~roundTrip \== deck~bytes then do
  say 'FATAL: lossless round-trip failed'
  exit 3
end
say 'BUNDYSLAM' profile
say 'SOURCE' path
say 'PHYSICAL CARDS' deck~cards~items
say 'LOGICAL STATEMENTS' deck~statements~items
say 'BYTE ROUNDTRIP PASS'
say 'DIAGNOSTICS' deck~diagnostics~items
do d over deck~diagnostics
  say d['CARD'] d['CODE'] d['DETAIL']
end
say 'QUALIFICATION NOT_JES_TESTED'
exit 0
::requires '../src/BundySlam.cls'
