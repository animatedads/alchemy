/* Executed by whichever ooRexx is on PATH, no hidden Python fallback. */
numeric digits 16
x = .array~of(1,2,3)
if x~items <> 3 then exit 2
y = .directory~new
y['rexx'] = 'working'
if y['rexx'] <> 'working' then exit 2
if 1/8 <> 0.125 then exit 2
say 'PASS ooRexx core arithmetic, arrays and directories; digits='||digits()
exit 0
