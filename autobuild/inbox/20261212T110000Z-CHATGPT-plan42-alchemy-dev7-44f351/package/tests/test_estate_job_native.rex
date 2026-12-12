/* Local oracle for the same job class the estate emulator loads. */
probe = .Plan42EstateJob~new('', 1)
if probe~steps \== 5 then do; say 'FAIL steps'; exit 1; end
n = probe~zero
do k = 1 to probe~steps
 v = probe~compute(k)
 if v \== 1 then do; say 'FAIL step' k; exit 1; end
 n = probe~add(n, v)
end
if n \== 5 then do; say 'FAIL aggregate' n; exit 1; end
if probe~report(n) \== 'Plan42 facade 5/5 no dispatch' then do; say 'FAIL report'; exit 1; end
say 'PASS Plan42 EstateJob native semantic oracle (5/5, no dispatch)'
::requires 'tests/estate_emulator/Plan42EstateJob.cls'
