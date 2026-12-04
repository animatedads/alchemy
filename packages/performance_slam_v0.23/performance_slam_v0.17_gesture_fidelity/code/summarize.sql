-- Candidate classification, never identity approval.
INSERT OR REPLACE INTO shot_frame_summary
WITH per_sample AS (
 SELECT s.*, EXISTS(SELECT 1 FROM pose_obs p WHERE p.sample_id=s.id AND
 (p.left_arm_valid OR p.right_arm_valid)) AS arm
 FROM sample s JOIN capture_pass cp ON cp.id=s.pass_id WHERE cp.state='complete'
), agg AS (
 SELECT pass_id,shot_id,count(*) AS frames,sum(face_count>0) AS face_frames,
 sum(coalesce(pose_count,0)>0) AS pose_frames,sum(arm) AS arm_frames,
 sum(coalesce(hand_count,0)>0) AS hand_frames,
 sum(face_count>1 OR coalesce(pose_count,0)>1) AS multiple_frames,count(pose_count) AS pose_sampled
 FROM per_sample GROUP BY pass_id,shot_id
), heights AS (
 SELECT s.pass_id,s.shot_id,f.head_height,
 row_number() OVER(PARTITION BY s.pass_id,s.shot_id ORDER BY f.head_height) rn,
 count(*) OVER(PARTITION BY s.pass_id,s.shot_id) n
 FROM framing f JOIN sample s ON s.id=f.sample_id WHERE f.head_height IS NOT NULL AND f.quality!='multiple-review'
), med AS (
 SELECT pass_id,shot_id,avg(head_height) h FROM heights WHERE rn IN ((n+1)/2,(n+2)/2) GROUP BY pass_id,shot_id
), crops AS (
 SELECT s.pass_id,s.shot_id,min(f.crop_x) x,min(f.crop_y) y,max(f.crop_x+f.crop_w) x1,max(f.crop_y+f.crop_h) y1
 FROM framing f JOIN sample s ON s.id=f.sample_id WHERE f.quality!='multiple-review' GROUP BY s.pass_id,s.shot_id
), bounds AS (
 SELECT *,min(1,max(x1-x,y1-y)) AS size FROM crops
)
SELECT a.pass_id,a.shot_id,frames,face_frames,pose_frames,arm_frames,hand_frames,multiple_frames,med.h,
 min(1-size,max(0,(x+x1-size)/2)),min(1-size,max(0,(y+y1-size)/2)),size,size,
 CASE WHEN face_frames=0 AND pose_frames=0 THEN 'no-person'
 WHEN face_frames=0 THEN 'insert-or-review'
 WHEN multiple_frames>frames*.1 THEN 'multi-person-review'
 WHEN face_frames>=frames*.8 AND pose_frames>=pose_sampled*.8
  AND shot.end_ms-shot.start_ms>=1000 THEN 'stable-single-presenter-candidate'
 ELSE 'insert-or-review' END
FROM agg a JOIN shot ON shot.id=a.shot_id
LEFT JOIN med ON med.pass_id=a.pass_id AND med.shot_id=a.shot_id
LEFT JOIN bounds b ON b.pass_id=a.pass_id AND b.shot_id=a.shot_id;

-- Only canonical dense capture passes, only single face + pose with usable wrists.
-- Continuous active sequences, gap or cut => new sequence. Motion threshold is
-- shoulder widths per second (heuristic), not an emotion label.
INSERT OR IGNORE INTO gesture_set(pass_id,shot_id,track_id,start_ms,end_ms,samples,mean_motion,peak_motion,hand_shape,audio_pitch_mean,audio_rms_mean)
WITH active AS (
 SELECT s.pass_id,s.shot_id,p.track_id,s.t_ms,p.motion,s.pitch_hz,s.audio_rms,
 cp.step_ms*cp.pose_stride AS spacing
 FROM pose_obs p JOIN sample s ON s.id=p.sample_id JOIN capture_pass cp ON cp.id=s.pass_id
 WHERE cp.state='complete' AND cp.step_ms<=80 AND cp.step_ms*cp.pose_stride<=160
 AND (cp.label IN ('presenter-360p','gesture-360p') OR (cp.label='dense-360p' AND cp.source_id IN
 (SELECT id FROM source WHERE channel_hint='wrestletalk')) OR cp.label LIKE 'train-%')
 AND s.shot_id NOT IN (SELECT id FROM shot WHERE review='transition-review')
 AND s.face_count=1 AND s.pose_count=1 AND p.motion>=.65
 AND (p.left_arm_valid OR p.right_arm_valid)
 AND EXISTS(SELECT 1 FROM face_obs f WHERE f.sample_id=s.id AND f.track_id=p.track_id)
), gap AS (
 SELECT *,CASE WHEN t_ms-lag(t_ms) OVER(PARTITION BY pass_id,shot_id,track_id ORDER BY t_ms)<=spacing*1.5
 THEN 0 ELSE 1 END AS new_sequence FROM active
), grouped AS (
 SELECT *,sum(new_sequence) OVER(PARTITION BY pass_id,shot_id,track_id ORDER BY t_ms) AS seq FROM gap
), chunks AS (
 SELECT *, (t_ms-min(t_ms) OVER(PARTITION BY pass_id,shot_id,track_id,seq))/4000 AS chunk FROM grouped
), ranges AS (
 SELECT pass_id,shot_id,track_id,min(t_ms) t0,max(t_ms) t1,count(*) n,avg(motion) energy,max(motion) peak,
 avg(pitch_hz) pitch,avg(audio_rms) rms FROM chunks
 GROUP BY pass_id,shot_id,track_id,seq,chunk HAVING count(*)>=3
)
SELECT r.pass_id,r.shot_id,r.track_id,t0,t1,n,energy,peak,
 (SELECT h.shape FROM hand_obs h JOIN sample s ON s.id=h.sample_id
 WHERE h.track_id=r.track_id AND s.pass_id=r.pass_id AND s.t_ms BETWEEN t0 AND t1
 GROUP BY h.shape ORDER BY count(*) DESC,h.shape LIMIT 1),pitch,rms FROM ranges r;


INSERT OR IGNORE INTO character_profile(id,display_name,description,body_model,face_model,review_state)
VALUES('phoebe-wave-candidate','Phoebe waving hands reference','User-labelled acted presentation; candidate motion only','xbot-v0.14','facecap-51','candidate');
INSERT OR IGNORE INTO character_binding
SELECT 'phoebe-wave-candidate',tr.id,'candidate','Single-face capture outside transition; user-designated reference; not approved identity'
FROM subject_track tr JOIN capture_pass cp ON cp.id=tr.pass_id JOIN shot sh ON sh.id=tr.shot_id
WHERE cp.state='complete' AND cp.label='train-phoebe-native' AND sh.review!='transition-review'
AND EXISTS(SELECT 1 FROM face_obs f WHERE f.track_id=tr.id);
UPDATE gesture_set SET profile_id='phoebe-wave-candidate' WHERE track_id IN
(SELECT track_id FROM character_binding WHERE profile_id='phoebe-wave-candidate');
UPDATE character_profile SET
 body_energy=(SELECT avg(g.mean_motion) FROM gesture_set g WHERE g.profile_id=character_profile.id),
 gesture_count=(SELECT count(*) FROM gesture_set g WHERE g.profile_id=character_profile.id),
 face_brow_level=(SELECT avg(f.brow) FROM face_obs f JOIN character_binding b ON b.track_id=f.track_id WHERE b.profile_id=character_profile.id),
 face_smile_level=(SELECT avg(f.smile) FROM face_obs f JOIN character_binding b ON b.track_id=f.track_id WHERE b.profile_id=character_profile.id);
