/* Verify native candidate ranking and held-out result without treating them as field evidence. */
numeric digits 16
parse arg resultFile
if resultFile = '' then exit 2
sep = '09'x
input = .stream~new(resultFile)
if input~open('read') <> 'READY:' then exit 2
header = 'cell_id'||sep||'best_recording_start_utc_s'||sep||'fit_reduced_chi2'||sep||'holdout_mean_chi2'||sep||'fit_count'||sep||'holdout_count'||sep||'ridge_count'
call check input~linein = header, 'header'
call check input~lines = 2, 'two ranked receiver cells'
a = input~linein~makeArray(sep)
b = input~linein~makeArray(sep)
call check a[1] = 'CELL_VALID', 'best cell'
call check abs(a[2]-995) < 0.00001, 'common clock recovered'
call check a[3] < 0.00001, 'training ridge fit residual'
call check a[4] < 0.00001, 'held-out ridge residual'
call check a[5] = 12 & a[6] = 4 & a[7] = 2, 'fit/heldout/ridge counts'
call check b[1] = 'CELL_DISTRACTOR', 'second cell'
call check b[3] > a[3]+0.01, 'worse hypothesis retained and ranked'
input~close
say 'PASS joint two-flight Doppler ridge fit, shared clock, holdout and alternatives'
exit 0
check: procedure
 use arg ok, why
 if \ok then do
  say 'FAIL ridge fit:' why
  exit 1
 end
 return
