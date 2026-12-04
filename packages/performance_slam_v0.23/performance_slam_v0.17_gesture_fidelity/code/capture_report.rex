/* Architecture: Tom Dyer | Coding: ChatGPT. Capture evidence from SQLite. */
parse arg path output
db=.py~import("sqlite3")~connect(path)
rows=.array~new
sql="SELECT src.id,src.name,src.duration_ms,cp.label,(SELECT count(*) FROM shot sh WHERE sh.source_id=src.id),count(s.id),sum(s.face_count>0),count(s.pose_count),sum(coalesce(s.pose_count,0)>0),sum(coalesce(s.hand_count,0)>0),cp.state FROM source src JOIN capture_pass cp ON cp.source_id=src.id JOIN sample s ON s.pass_id=cp.id GROUP BY cp.id ORDER BY src.name"
do r over db~execute(sql)
 row=.directory~new
 i=0
 do n over .array~of("sha256","sourceName","pictureMs","pass","shots","sampleFrames","faceFrames","poseSampled","poseDetected","handDetected","state")
  row[n]=r[i]~string;i+=1
 end
 rows~append(row)
end
out=.directory~new;out["sources"]=rows
out["gestures"]=db~execute("SELECT count(*) FROM gesture_set")~fetchone[0]~string
out["faceObservations"]=db~execute("SELECT count(*) FROM face_obs")~fetchone[0]~string
out["integrity"]=db~execute("PRAGMA integrity_check")~fetchone[0]~string
out["fkErrors"]=.py~len(db~execute("PRAGMA foreign_key_check")~fetchall)~string
.json~toJsonFile(output,out);db~close
::requires "python.cls"
::requires "json.cls"
