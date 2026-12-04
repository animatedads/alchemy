/* Architecture: Tom Dyer | Coding: ChatGPT
   Candidate short expression/gaze events independent of speech/pose.
   Compute differences on 160 ms neighbourhoods in the captured weights.
   No identity recognition, emotional inference, or audio-to-emotion labels. */
numeric digits 16
parse arg path
db=.py~import("sqlite3")~connect(path,.py~kw("timeout",60));np=.py~import("numpy")
ignore=db~execute("PRAGMA foreign_keys=ON")
ignore=db~execute("CREATE TABLE IF NOT EXISTS reaction_feature(sample_id INTEGER REFERENCES sample(id) ON DELETE CASCADE,track_id INTEGER REFERENCES subject_track(id) ON DELETE CASCADE,family TEXT NOT NULL,channel TEXT NOT NULL,delta REAL NOT NULL,rate REAL NOT NULL,PRIMARY KEY(sample_id,track_id,family))")
/* Audit and rerun this feature derivation without mutating capture evidence. */
ignore=db~execute("DELETE FROM reaction_feature")
ignore=db~execute("DELETE FROM reaction_event WHERE review_state='candidate' AND kind<>'body-motion'")
groups=.directory~new;names=.directory~new
do r over db~execute("SELECT idx,name FROM blend_channel ORDER BY idx")
 i=r[0]~string;name=r[1]~string;names[i]=name
 family=.nil
 select
  when name~left(4)=="brow" then family="brow"
  when name~left(7)=="eyeLook" then family="gaze"
  when name~left(8)=="eyeBlink" then family="blink"
  when name~left(7)=="eyeWide" | name~left(9)=="eyeSquint" then family="eye-aperture"
  when name~left(10)=="mouthSmile" | name~left(10)=="mouthFrown" | name~left(5)=="cheek" | name~left(4)=="nose" then family="expression"
  otherwise nop
 end
 if family==.nil then iterate
 if \groups~hasIndex(family) then groups[family]=.array~new
 groups[family]~append(i+0)
end
hist=.directory~new
sql="SELECT s.id,s.t_ms,f.track_id,f.weights,s.shot_id FROM face_obs f JOIN sample s ON s.id=f.sample_id JOIN capture_pass cp ON cp.id=s.pass_id JOIN shot sh ON sh.id=s.shot_id WHERE cp.state='complete' AND cp.label='train-portrait-360w' AND sh.review!='transition-review' AND s.face_count=1 ORDER BY f.track_id,s.t_ms"
do r over db~execute(sql)
 sample=r[0]~string;t=r[1]~string;track=r[2]~string
 w=np~frombuffer(.py~box("bytes",r[3]),.py~kw("dtype","<f4"))
 if \hist~hasIndex(track) then hist[track]=.queue~new
 q=hist[track]
 do while q~items>0
  old=q~peek; if t-old[1]<=200 then leave
  drop=q~pull
 end
 if q~items>0 then do
  old=q~peek;dt=t-old[1]
  if dt>=120 then do
   diff=np~subtract(w,old[2])
   do family over groups~allIndexes
    subset=np~take(diff,groups[family])
    idx=np~argmax(np~abs(subset))~string+1
    delta=subset[idx-1]~string+0
    threshold=.18;if family=="blink" then threshold=.35
    if abs(delta)<threshold then iterate
    name=names[groups[family][idx]]
    if delta<0 then name=name":fall";else name=name":rise"
    rate=abs(delta)*1000/dt
    ignore=db~execute("INSERT INTO reaction_feature VALUES(?,?,?,?,?,?)",.array~of(sample,track,family,name,delta,rate))
   end
  end
 end
 q~queue(.array~of(t,w))
end
db~commit
/* Peaks within 320 ms of another candidate channel change of same family
   become one event; choose strongest measured change. Window contains
   context before/after, clipped to detected shot boundaries. */
sql="INSERT OR IGNORE INTO reaction_event(episode_id,pass_id,shot_id,track_id,start_ms,peak_ms,end_ms,kind,channel,peak_rate) "||,
 "WITH a AS (SELECT f.*,s.pass_id,s.shot_id,s.t_ms,lag(s.t_ms) OVER(PARTITION BY f.track_id,f.family ORDER BY s.t_ms) prev FROM reaction_feature f JOIN sample s ON s.id=f.sample_id),"||,
 "b AS (SELECT *,sum(CASE WHEN t_ms-prev<=320 THEN 0 ELSE 1 END) OVER(PARTITION BY track_id,family ORDER BY t_ms) seq FROM a),"||,
 "c AS (SELECT *,row_number() OVER(PARTITION BY track_id,family,seq ORDER BY rate DESC,t_ms) rn FROM b) "||,
 "SELECT e.id,c.pass_id,c.shot_id,c.track_id,max(sh.start_ms,e.start_ms,c.t_ms-240),c.t_ms,min(sh.end_ms-1,e.end_ms-1,c.t_ms+400),c.family,c.channel,c.rate "||,
 "FROM c JOIN shot sh ON sh.id=c.shot_id JOIN capture_pass cp ON cp.id=c.pass_id JOIN reaction_episode e ON e.source_id=cp.source_id AND c.t_ms>=e.start_ms AND c.t_ms<e.end_ms WHERE rn=1"
ignore=db~execute(sql)
/* Existing body/hand events provide the other motion layer. */
ignore=db~execute("INSERT OR IGNORE INTO reaction_event(episode_id,pass_id,shot_id,track_id,start_ms,peak_ms,end_ms,kind,channel,peak_rate) SELECT e.id,g.pass_id,g.shot_id,g.track_id,g.start_ms,(SELECT s.t_ms FROM pose_obs p JOIN sample s ON s.id=p.sample_id WHERE p.track_id=g.track_id AND s.t_ms BETWEEN g.start_ms AND g.end_ms ORDER BY p.motion DESC,s.t_ms LIMIT 1),g.end_ms,'body-motion',coalesce(g.hand_shape,'unclassified-hand'),g.peak_motion FROM gesture_set g JOIN capture_pass cp ON cp.id=g.pass_id JOIN reaction_episode e ON e.source_id=cp.source_id AND g.start_ms>=e.start_ms AND g.end_ms<e.end_ms")
db~commit
do r over db~execute("SELECT kind,count(*) FROM reaction_event GROUP BY kind ORDER BY kind");say r~string;end
db~close
::requires "python.cls"
