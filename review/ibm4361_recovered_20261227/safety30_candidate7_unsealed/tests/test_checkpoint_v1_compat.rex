/* Safety30 candidate7: candidate6 IBM4361_CHECKPOINT/1 files remain readable. */
fixture='tests/fixtures/candidate6_checkpoint_v1_minimal.state'
cp=.IBM4361Checkpoint~new
m=cp~load(fixture)
if m~channels~deviceNumbers~items<>1 then do; say 'FAIL v1 device count'; exit 1; end
if m~channels~device(x2d('001F'))~deviceType<>'3215' then do; say 'FAIL v1 device identity'; exit 1; end
v2=cp~freeze(m)~encoded
if v2~pos('IBM4361_CHECKPOINT 2')<>1 then do; say 'FAIL v1 upgrade refreeze header'; exit 1; end
if v2~pos('CHANNELS IBM370_CHANNEL_SUBSYSTEM_STATE/2 0 0 0 0')=0 then do; say 'FAIL v1 completion-count upgrade'; exit 1; end
say 'PASS test_checkpoint_v1_compat'
exit 0
::requires 'IBM4361Checkpoint.cls'
