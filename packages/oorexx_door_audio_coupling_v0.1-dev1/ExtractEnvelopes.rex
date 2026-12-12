#!/usr/bin/env rexx
/* ooRexx controller for the estate's FFmpeg PCM/metadata provider.
   Usage: rexx ExtractEnvelopes.rex input.mp4 envelope.csv
   Video/audio timestamps are taken from FFmpeg PTS, not fabricated time zero.
   Input paths restricted to a safe subset until provider argv binding is added. */
parse arg media out
if media = '' | out = '' then do
  say 'Usage: rexx ExtractEnvelopes.rex input.mp4 envelope.csv'; exit 2
end
allowed='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/_.-'
if verify(media,allowed) > 0 | verify(out,allowed) > 0 then do
  say 'ERROR: filenames must use letters, digits, / _ . -'; exit 2
end
if stream(media,'C','QUERY EXISTS') = '' then do
  say 'ERROR: no source video'; exit 2
end
bands='40:63 63:100 100:160 160:250 250:400 400:630 630:1000 1000:1600 1600:2500 2500:4000 4000:6000'
call stream out, 'C', 'OPEN WRITE REPLACE'
call lineout out, 'band,video_time_s,rms_db'
do i=1 to words(bands)
  b=word(bands,i); parse var b low ':' high
  center=(low+high)/2; width=high-low
  log=out||'.'||low||'_'||high||'.log'
  filter='aresample=16000,pan=mono|c0=.5*c0+.5*c1,bandpass=f='||center||':width_type=h:width='||width||',asetnsamples=n=533:p=0,astats=metadata=1:reset=1:measure_perchannel=RMS_level:measure_overall=none,ametadata=mode=print:file='||log
  cmd='ffmpeg -nostdin -hide_banner -loglevel error -i '||media||' -map 0:a:0 -af '||"'"||filter||"'"||' -f null -'
  address system cmd
  if rc <> 0 then do
    call stream out,'C','CLOSE'
    say 'ERROR: FFmpeg provider failed for band' b 'RC='rc; exit 3
  end
  t=''
  do while lines(log) > 0
    line=linein(log)
    if left(line,6)='frame:' then do
      p=pos('pts_time:',line)
      if p > 0 then t=substr(line,p+9)~strip
    end
    if left(line,25)='lavfi.astats.1.RMS_level=' & t <> '' then do
      v=substr(line,26)~strip
      if v='-inf' then v=-120
      if datatype(v,'N') then call lineout out, low||'-'||high||','||t||','||v
    end
  end
  call stream log,'C','CLOSE'
end
call stream out,'C','CLOSE'
say 'Audio envelopes written:' out
exit 0
