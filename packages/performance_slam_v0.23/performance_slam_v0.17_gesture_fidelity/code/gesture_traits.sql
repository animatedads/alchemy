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
