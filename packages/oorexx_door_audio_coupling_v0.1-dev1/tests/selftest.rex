#!/usr/bin/env rexx
/* Synthetic 150ms shifted signal, negative control, completely offline. */
parse arg root
if root='' then root='.'
audio = root||'/test_envelopes.csv'
motion = root||'/test_motion.csv'
out = root||'/test_result.csv'
call stream audio,'C','OPEN WRITE REPLACE'
call lineout audio,'band,video_time_s,rms_db'
/* strong independent pseudo-signal; audio directly encodes timestamps */
source = .array~new
do i=0 to 4820
  v= ((i*71+i*i*3) // 109)/109
  source[i+1]=v
  t=i/30
  call lineout audio,'630-1000,'||t||','||v
  call lineout audio,'250-400,'||t||','||((i*11+i*i*7)//103)/103
end
call stream audio,'C','CLOSE'
call stream motion,'C','OPEN WRITE REPLACE'
call lineout motion,'part,video_time_s,audio_bass_40_300_rms,audio_mid_300_2000_rms,audio_wide_50_6000_rms,mark_dx_px,mark_dy_px,mark_phase_response,mark_motion_rms_0p5s_px,scratch_dx_px,scratch_dy_px,scratch_phase_response,scratch_motion_rms_0p5s_px,plain_dx_px,plain_dy_px,plain_phase_response,plain_motion_rms_0p5s_px,usable_steady_interval'
do i=3000 to 4470
  t=i/30
  /* motion at frame i is caused by the audio signal five frames earlier */
  m=source[i-5+1]
  noise=source[i-21+1]
  row='B,'||t||',0,0,0,'||m||',0,1,0,'||noise||',0,1,0,'||noise||',0,1,0,True'
  call lineout motion,row
end
call stream motion,'C','CLOSE'
cmd='rexx '||root||'/DoorCoupling.rex '||motion||' '||audio||' '||out||' .166666667'
address system cmd
if rc <> 0 then do; say 'FAIL: runner rc='rc; exit 1; end
skip=linein(out)
pass=.false
 do while lines(out)>0
  row=linein(out)~makeArray(',')
  if row[1]='630-1000' then do
    say 'Synthetic correlation:' row[2] row[3]
    if row[2]>0.60 & row[3]>0.60 then pass=.true
  end
end
call stream out,'C','CLOSE'
if \pass then do; say 'FAIL: known shifted signal not recovered'; exit 1; end
say 'PASS: exact synthetic 150-167ms shift recovered, both disjoint windows'
exit 0
