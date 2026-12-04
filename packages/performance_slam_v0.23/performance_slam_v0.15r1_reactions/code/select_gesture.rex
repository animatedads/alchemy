/* Deterministic nearest-gesture query; selection not yet rendering. Architecture: Tom Dyer | Coding: ChatGPT */
parse arg config
j=.json~fromJsonFile(config)
db=.py~import("sqlite3")~connect(j["database"])
profile=j["profile"];energy=j["energy"];shape=j["handShape"];pitch=j["pitchHz"]
if j["allowCandidates"]==.true then status="candidate";else status="approved"
sql="SELECT g.id,g.profile_id,src.name,g.shot_id,g.start_ms,g.end_ms,g.mean_motion,g.hand_shape,g.audio_pitch_mean," ||,
 "abs(g.mean_motion-?)+CASE WHEN ? IS NULL OR g.hand_shape=? THEN 0 ELSE .5 END+" ||,
 "CASE WHEN ? IS NULL OR g.audio_pitch_mean IS NULL THEN 0 ELSE abs(g.audio_pitch_mean-?)/150.0 END AS distance " ||,
 "FROM gesture_set g JOIN capture_pass cp ON cp.id=g.pass_id JOIN source src ON src.id=cp.source_id " ||,
 "WHERE g.profile_id=? AND (g.review_state='approved' OR g.review_state=?) ORDER BY distance,g.id LIMIT 5"
n=0
do r over db~execute(sql,.array~of(energy,shape,shape,pitch,pitch,profile,status))
 say r~string;n+=1
end
if n=0 then say "No matching reviewed gesture (or candidates explicitly enabled)."
db~close
::requires "python.cls"
::requires "json.cls"
