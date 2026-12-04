-- Architecture: Tom Dyer | Coding: ChatGPT. Capture/character database v1.
PRAGMA foreign_keys=ON;
PRAGMA journal_mode=WAL;
PRAGMA synchronous=NORMAL;
CREATE TABLE IF NOT EXISTS source(
 id TEXT PRIMARY KEY, name TEXT NOT NULL, channel_hint TEXT, source_uri TEXT,
 duration_ms INTEGER NOT NULL, width INTEGER NOT NULL, height INTEGER NOT NULL,
 fps TEXT NOT NULL, scan_status TEXT NOT NULL DEFAULT 'pending',
 created_utc TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS shot(
 id INTEGER PRIMARY KEY, source_id TEXT NOT NULL REFERENCES source(id),
 ordinal INTEGER NOT NULL, start_ms INTEGER NOT NULL, end_ms INTEGER NOT NULL,
 cut_score REAL, review TEXT NOT NULL DEFAULT 'candidate',
 CHECK(end_ms>start_ms), UNIQUE(source_id,ordinal), UNIQUE(source_id,start_ms)
);
CREATE TABLE IF NOT EXISTS capture_pass(
 id INTEGER PRIMARY KEY, source_id TEXT NOT NULL REFERENCES source(id),
 label TEXT NOT NULL, width INTEGER NOT NULL, height INTEGER NOT NULL,
 start_ms INTEGER NOT NULL, end_ms INTEGER NOT NULL, step_ms INTEGER NOT NULL,
 pose_stride INTEGER NOT NULL, mode TEXT NOT NULL,
 model_manifest TEXT NOT NULL, state TEXT NOT NULL DEFAULT 'running',
 elapsed_seconds REAL, UNIQUE(source_id,label)
);
CREATE TABLE IF NOT EXISTS sample(
 id INTEGER PRIMARY KEY, pass_id INTEGER NOT NULL REFERENCES capture_pass(id) ON DELETE CASCADE,
 shot_id INTEGER NOT NULL REFERENCES shot(id), t_ms INTEGER NOT NULL,
 face_count INTEGER NOT NULL, pose_count INTEGER, hand_count INTEGER,
 audio_rms REAL, pitch_hz REAL, voicing REAL, audio_valid INTEGER NOT NULL DEFAULT 0,
 UNIQUE(pass_id,t_ms)
);
CREATE TABLE IF NOT EXISTS subject_track(
 id INTEGER PRIMARY KEY, pass_id INTEGER NOT NULL REFERENCES capture_pass(id) ON DELETE CASCADE,
 shot_id INTEGER NOT NULL REFERENCES shot(id), track_no INTEGER NOT NULL,
 identity_state TEXT NOT NULL DEFAULT 'anonymous', UNIQUE(pass_id,shot_id,track_no)
);
-- Packed little-endian IEEE float32: face Nx3, blendshapes 52 in manifest order,
-- face transform row-major 4x4; pose Nx5 x,y,z,visibility,presence; hands Nx3.
CREATE TABLE IF NOT EXISTS face_obs(
 sample_id INTEGER NOT NULL REFERENCES sample(id) ON DELETE CASCADE,
 track_id INTEGER NOT NULL REFERENCES subject_track(id) ON DELETE CASCADE,
 points BLOB NOT NULL, weights BLOB NOT NULL, transform BLOB,
 point_count INTEGER NOT NULL, channel_count INTEGER NOT NULL,
 x0 REAL,y0 REAL,x1 REAL,y1 REAL, brow REAL, smile REAL, jaw REAL,
 PRIMARY KEY(sample_id,track_id)
);
CREATE TABLE IF NOT EXISTS pose_obs(
 sample_id INTEGER NOT NULL REFERENCES sample(id) ON DELETE CASCADE,
 track_id INTEGER NOT NULL REFERENCES subject_track(id) ON DELETE CASCADE,
 image_points BLOB NOT NULL, world_points BLOB NOT NULL,
 point_count INTEGER NOT NULL, shoulder_span REAL,
 left_wrist_visibility REAL, right_wrist_visibility REAL,
 left_arm_valid INTEGER NOT NULL, right_arm_valid INTEGER NOT NULL,
 left_x REAL,left_y REAL,right_x REAL,right_y REAL,
 motion REAL, PRIMARY KEY(sample_id,track_id)
);
CREATE TABLE IF NOT EXISTS hand_obs(
 sample_id INTEGER NOT NULL REFERENCES sample(id) ON DELETE CASCADE,
 hand_no INTEGER NOT NULL, track_id INTEGER REFERENCES subject_track(id) ON DELETE CASCADE,
 side TEXT, detector_handedness TEXT NOT NULL, score REAL NOT NULL, distance REAL,
 image_points BLOB NOT NULL, world_points BLOB NOT NULL, shape TEXT NOT NULL,
 PRIMARY KEY(sample_id,hand_no)
);
CREATE TABLE IF NOT EXISTS framing(
 sample_id INTEGER NOT NULL REFERENCES sample(id) ON DELETE CASCADE,
 track_id INTEGER NOT NULL REFERENCES subject_track(id) ON DELETE CASCADE,
 head_x REAL,head_y REAL,head_height REAL,body_x0 REAL,body_y0 REAL,body_x1 REAL,body_y1 REAL,
 crop_x REAL,crop_y REAL,crop_w REAL,crop_h REAL, quality TEXT NOT NULL,
 PRIMARY KEY(sample_id,track_id)
);
CREATE TABLE IF NOT EXISTS blend_channel(idx INTEGER PRIMARY KEY,name TEXT NOT NULL UNIQUE);
CREATE TABLE IF NOT EXISTS shot_frame_summary(
 pass_id INTEGER NOT NULL REFERENCES capture_pass(id) ON DELETE CASCADE,
 shot_id INTEGER NOT NULL REFERENCES shot(id), frames INTEGER NOT NULL, face_frames INTEGER NOT NULL,
 pose_frames INTEGER NOT NULL, arm_frames INTEGER NOT NULL, hand_frames INTEGER NOT NULL,
 multiple_frames INTEGER NOT NULL, median_head_height REAL, crop_x REAL,crop_y REAL,crop_w REAL,crop_h REAL,
 scene_status TEXT NOT NULL, PRIMARY KEY(pass_id,shot_id)
);
CREATE TABLE IF NOT EXISTS character_profile(
 id TEXT PRIMARY KEY, display_name TEXT NOT NULL, description TEXT NOT NULL,
 body_model TEXT NOT NULL, face_model TEXT NOT NULL, review_state TEXT NOT NULL,
 body_energy REAL, face_brow_level REAL, face_smile_level REAL, gesture_count INTEGER DEFAULT 0
);
CREATE TABLE IF NOT EXISTS character_binding(
 profile_id TEXT NOT NULL REFERENCES character_profile(id), track_id INTEGER NOT NULL REFERENCES subject_track(id),
 approval_state TEXT NOT NULL, provenance TEXT NOT NULL,
 PRIMARY KEY(profile_id,track_id)
);
CREATE TABLE IF NOT EXISTS gesture_set(
 id INTEGER PRIMARY KEY, profile_id TEXT REFERENCES character_profile(id),
 pass_id INTEGER NOT NULL REFERENCES capture_pass(id),shot_id INTEGER NOT NULL REFERENCES shot(id),
 track_id INTEGER NOT NULL REFERENCES subject_track(id),
 start_ms INTEGER NOT NULL,end_ms INTEGER NOT NULL, samples INTEGER NOT NULL, mean_motion REAL NOT NULL,
 peak_motion REAL NOT NULL, hand_shape TEXT, audio_pitch_mean REAL, audio_rms_mean REAL,
 review_state TEXT NOT NULL DEFAULT 'candidate', UNIQUE(pass_id,track_id,start_ms)
);
CREATE TABLE IF NOT EXISTS meta_character(
 id TEXT PRIMARY KEY, display_name TEXT, body_model TEXT, face_model TEXT,
 brow_gain REAL NOT NULL, smile_gain REAL NOT NULL, gesture_gain REAL NOT NULL,
 review_state TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS meta_component(
 meta_id TEXT NOT NULL REFERENCES meta_character(id), profile_id TEXT NOT NULL REFERENCES character_profile(id),
 body_weight REAL NOT NULL, expression_weight REAL NOT NULL,
 PRIMARY KEY(meta_id,profile_id)
);
CREATE INDEX IF NOT EXISTS sample_shot_time ON sample(shot_id,pass_id,t_ms);
CREATE INDEX IF NOT EXISTS face_track ON face_obs(track_id,sample_id);
CREATE INDEX IF NOT EXISTS pose_track ON pose_obs(track_id,sample_id);
CREATE INDEX IF NOT EXISTS hand_track ON hand_obs(track_id,sample_id);
CREATE INDEX IF NOT EXISTS gesture_profile ON gesture_set(profile_id,review_state,mean_motion);
CREATE VIEW IF NOT EXISTS pass_coverage AS
SELECT p.id,p.label,p.source_id,p.width,p.height,p.step_ms,p.state,
 count(s.id) frames,sum(s.face_count>0) face_frames,
 count(s.pose_count) pose_sampled,sum(s.pose_count>0) pose_frames,
 count(s.hand_count) hand_sampled,sum(s.hand_count>0) hand_frames,
 sum(s.face_count>1 OR coalesce(s.pose_count,0)>1) multiple_frames,
 sum(s.audio_valid) audio_frames,sum(s.pitch_hz IS NOT NULL) voiced_frames
FROM capture_pass p LEFT JOIN sample s ON s.pass_id=p.id GROUP BY p.id;
CREATE TABLE IF NOT EXISTS profile_reference(
 profile_id TEXT NOT NULL REFERENCES character_profile(id),
 description TEXT NOT NULL, source_sha256 TEXT, asset TEXT,
 PRIMARY KEY(profile_id,description)
);
CREATE INDEX IF NOT EXISTS shot_source ON shot(source_id,start_ms);
CREATE INDEX IF NOT EXISTS framing_track ON framing(track_id,sample_id);
CREATE INDEX IF NOT EXISTS binding_track ON character_binding(track_id);
CREATE VIEW IF NOT EXISTS gesture_frames AS
SELECT g.id gesture_id,s.t_ms,s.t_ms-g.start_ms local_ms,s.audio_rms,s.pitch_hz,s.voicing,
 f.weights,f.transform,p.image_points pose_image,p.world_points pose_world,
 p.left_arm_valid,p.right_arm_valid,p.motion
FROM gesture_set g JOIN sample s ON s.pass_id=g.pass_id AND s.shot_id=g.shot_id AND s.t_ms BETWEEN g.start_ms AND g.end_ms
LEFT JOIN face_obs f ON f.sample_id=s.id AND f.track_id=g.track_id
LEFT JOIN pose_obs p ON p.sample_id=s.id AND p.track_id=g.track_id;
CREATE VIEW IF NOT EXISTS gesture_hands AS
SELECT g.id gesture_id,s.t_ms,h.side,h.shape,h.image_points,h.world_points,h.score,h.distance
FROM gesture_set g JOIN sample s ON s.pass_id=g.pass_id AND s.shot_id=g.shot_id AND s.t_ms BETWEEN g.start_ms AND g.end_ms
JOIN hand_obs h ON h.sample_id=s.id AND h.track_id=g.track_id;
CREATE TABLE IF NOT EXISTS face_channel_stats(
 profile_id TEXT NOT NULL REFERENCES character_profile(id), channel_idx INTEGER NOT NULL REFERENCES blend_channel(idx),
 frames INTEGER NOT NULL,p10 REAL NOT NULL,median REAL NOT NULL,p90 REAL NOT NULL,
 PRIMARY KEY(profile_id,channel_idx)
);
CREATE TABLE IF NOT EXISTS scene_transition(
 source_id TEXT NOT NULL REFERENCES source(id), start_ms INTEGER NOT NULL, end_ms INTEGER NOT NULL,
 kind TEXT NOT NULL, peak_score REAL NOT NULL, review_state TEXT NOT NULL DEFAULT 'candidate',
 PRIMARY KEY(source_id,start_ms), CHECK(end_ms>start_ms)
);
CREATE TABLE IF NOT EXISTS reaction_episode(
 id INTEGER PRIMARY KEY,source_id TEXT NOT NULL REFERENCES source(id),start_ms INTEGER NOT NULL,end_ms INTEGER NOT NULL,
 label TEXT NOT NULL,provenance TEXT NOT NULL,review_state TEXT NOT NULL,
 UNIQUE(source_id,start_ms),CHECK(end_ms>start_ms)
);
CREATE TABLE IF NOT EXISTS reaction_event(
 id INTEGER PRIMARY KEY,episode_id INTEGER REFERENCES reaction_episode(id),pass_id INTEGER NOT NULL REFERENCES capture_pass(id) ON DELETE CASCADE,
 shot_id INTEGER NOT NULL REFERENCES shot(id),track_id INTEGER NOT NULL REFERENCES subject_track(id),
 start_ms INTEGER NOT NULL,peak_ms INTEGER NOT NULL,end_ms INTEGER NOT NULL,kind TEXT NOT NULL,
 channel TEXT NOT NULL,peak_rate REAL NOT NULL,review_state TEXT NOT NULL DEFAULT 'candidate',
 UNIQUE(pass_id,track_id,peak_ms,kind),CHECK(start_ms<=peak_ms AND peak_ms<=end_ms)
);
CREATE TABLE IF NOT EXISTS reaction_feature(
 sample_id INTEGER REFERENCES sample(id) ON DELETE CASCADE,
 track_id INTEGER REFERENCES subject_track(id) ON DELETE CASCADE,
 family TEXT NOT NULL,channel TEXT NOT NULL,delta REAL NOT NULL,rate REAL NOT NULL,
 PRIMARY KEY(sample_id,track_id,family)
);
CREATE TABLE IF NOT EXISTS gesture_traits(
 gesture_id INTEGER PRIMARY KEY REFERENCES gesture_set(id) ON DELETE CASCADE,
 samples INTEGER NOT NULL, hand_coverage REAL NOT NULL,
 source_high_fraction REAL NOT NULL, rig_high_fraction REAL NOT NULL,
 source_mean_height REAL NOT NULL, rig_mean_height REAL NOT NULL,
 source_wrist_speed REAL NOT NULL, rig_wrist_speed REAL NOT NULL,
 source_asymmetry REAL NOT NULL, rig_asymmetry REAL NOT NULL,
 finger_bend_change REAL, observed_finger_transitions INTEGER NOT NULL,
 finger_direction_error REAL, arm_direction_error REAL NOT NULL,
 mean_wrist_position_error REAL, max_wrist_position_error REAL,
 high_hand_lateral_reversals INTEGER, trait_version TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS gesture_traits_coverage ON gesture_traits(hand_coverage);
