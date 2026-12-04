-- All ID offsets computed before any insertion. New source SHA only.
-- Called via merge_reactions.rex inside an explicit transaction.
CREATE TEMP TABLE offsets AS SELECT
 coalesce((SELECT max(id) FROM shot),0) sh,
 coalesce((SELECT max(id) FROM capture_pass),0) cp,
 coalesce((SELECT max(id) FROM sample),0) sa,
 coalesce((SELECT max(id) FROM subject_track),0) tr,
 coalesce((SELECT max(id) FROM gesture_set),0) ge,
 coalesce((SELECT max(id) FROM reaction_episode),0) ep,
 coalesce((SELECT max(id) FROM reaction_event),0) ev;
INSERT INTO source SELECT * FROM incoming.source;
INSERT INTO shot SELECT id+o.sh,source_id,ordinal,start_ms,end_ms,cut_score,review FROM incoming.shot CROSS JOIN offsets o;
INSERT INTO capture_pass SELECT id+o.cp,source_id,label,width,height,start_ms,end_ms,step_ms,pose_stride,mode,model_manifest,state,elapsed_seconds FROM incoming.capture_pass CROSS JOIN offsets o;
INSERT INTO sample SELECT id+o.sa,pass_id+o.cp,shot_id+o.sh,t_ms,face_count,pose_count,hand_count,audio_rms,pitch_hz,voicing,audio_valid FROM incoming.sample CROSS JOIN offsets o;
INSERT INTO subject_track SELECT id+o.tr,pass_id+o.cp,shot_id+o.sh,track_no,identity_state FROM incoming.subject_track CROSS JOIN offsets o;
INSERT INTO face_obs SELECT sample_id+o.sa,track_id+o.tr,points,weights,transform,point_count,channel_count,x0,y0,x1,y1,brow,smile,jaw FROM incoming.face_obs CROSS JOIN offsets o;
INSERT INTO pose_obs SELECT sample_id+o.sa,track_id+o.tr,image_points,world_points,point_count,shoulder_span,left_wrist_visibility,right_wrist_visibility,left_arm_valid,right_arm_valid,left_x,left_y,right_x,right_y,motion FROM incoming.pose_obs CROSS JOIN offsets o;
INSERT INTO hand_obs SELECT sample_id+o.sa,hand_no,track_id+o.tr,side,detector_handedness,score,distance,image_points,world_points,shape FROM incoming.hand_obs CROSS JOIN offsets o;
INSERT INTO framing SELECT sample_id+o.sa,track_id+o.tr,head_x,head_y,head_height,body_x0,body_y0,body_x1,body_y1,crop_x,crop_y,crop_w,crop_h,quality FROM incoming.framing CROSS JOIN offsets o;
INSERT OR IGNORE INTO blend_channel SELECT * FROM incoming.blend_channel;
INSERT INTO shot_frame_summary SELECT pass_id+o.cp,shot_id+o.sh,frames,face_frames,pose_frames,arm_frames,hand_frames,multiple_frames,median_head_height,crop_x,crop_y,crop_w,crop_h,scene_status FROM incoming.shot_frame_summary CROSS JOIN offsets o;
INSERT INTO character_profile SELECT * FROM incoming.character_profile;
INSERT INTO character_binding SELECT profile_id,track_id+o.tr,approval_state,provenance FROM incoming.character_binding CROSS JOIN offsets o;
INSERT INTO gesture_set SELECT id+o.ge,profile_id,pass_id+o.cp,shot_id+o.sh,track_id+o.tr,start_ms,end_ms,samples,mean_motion,peak_motion,hand_shape,audio_pitch_mean,audio_rms_mean,review_state FROM incoming.gesture_set CROSS JOIN offsets o;
INSERT INTO face_channel_stats SELECT * FROM incoming.face_channel_stats;
INSERT INTO scene_transition SELECT * FROM incoming.scene_transition;
INSERT INTO reaction_episode SELECT id+o.ep,source_id,start_ms,end_ms,label,provenance,review_state FROM incoming.reaction_episode CROSS JOIN offsets o;
INSERT INTO reaction_event SELECT id+o.ev,episode_id+o.ep,pass_id+o.cp,shot_id+o.sh,track_id+o.tr,start_ms,peak_ms,end_ms,kind,channel,peak_rate,review_state FROM incoming.reaction_event CROSS JOIN offsets o;
INSERT INTO reaction_feature SELECT sample_id+o.sa,track_id+o.tr,family,channel,delta,rate FROM incoming.reaction_feature CROSS JOIN offsets o;
INSERT INTO gesture_traits SELECT gesture_id+o.ge,samples,hand_coverage,source_high_fraction,rig_high_fraction,source_mean_height,rig_mean_height,source_wrist_speed,rig_wrist_speed,source_asymmetry,rig_asymmetry,finger_bend_change,observed_finger_transitions,finger_direction_error,arm_direction_error,mean_wrist_position_error,max_wrist_position_error,high_hand_lateral_reversals,trait_version FROM incoming.gesture_traits CROSS JOIN offsets o;
DROP TABLE offsets;
