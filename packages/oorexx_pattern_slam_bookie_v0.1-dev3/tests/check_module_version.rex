/* check_module_version.rex -- every Bookmaker class answers ~module_version and
   ~module_lastChanged, class and instance alike (an Alchemy rule from Tom Dyer).
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 10 December 2026. */
fails = 0
do cls over .array~of(.BkRun, .BkProgressTarget)
  v = cls~module_version
  d = cls~module_lastChanged
  if v \== '0.1-dev3' then do
    say 'FAIL' cls~id 'class module_version' v
    fails = fails + 1
  end
  if \datatype(changestr('-', d, ''), 'W') | length(d) \= 10 then do
    say 'FAIL' cls~id 'class module_lastChanged' d
    fails = fails + 1
  end
end
r = .BkRun~new
if r~module_version \== .BkRun~module_version then fails = fails + 1
if r~module_lastChanged \== .BkRun~module_lastChanged then fails = fails + 1
t = .BkProgressTarget~new('progress', 'INTERNAL')
if t~module_version \== .BkProgressTarget~module_version then fails = fails + 1
if t~module_lastChanged \== .BkProgressTarget~module_lastChanged then fails = fails + 1
if fails = 0 then say 'PASS module_version and module_lastChanged on 2 classes, class and instance'
else say 'FAIL' fails 'module_version checks'
exit (fails > 0)

::requires "BookieLog.cls"
