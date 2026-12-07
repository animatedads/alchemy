/* Changing HOLDOUT only must not alter the training-selected clock. */
numeric digits 16
parse arg path
if path = '' then exit 2
sep = '09'x
input = .stream~new(path)
if input~open('read') <> 'READY:' then exit 2
header = input~linein
if header <> 'cell_id'||sep||'best_recording_start_utc_s'||sep||'fit_reduced_chi2'||sep||'holdout_mean_chi2'||sep||'fit_count'||sep||'holdout_count'||sep||'ridge_count' then exit 1
if input~lines < 1 then exit 1
row = input~linein~makeArray(sep)
if row[1] <> 'CELL_VALID' then exit 1
if abs(row[2]-995) > 0.00001 then exit 1
if row[3] > 0.00001 then exit 1
if row[4] < 1000 then exit 1
say 'PASS withheld measurement cannot influence fit or clock selection'
exit 0
