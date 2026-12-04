/* Architecture: Tom Dyer | Coding: ChatGPT. Actual source/rig trait measures.
   Writes only derived traits using SQLite via python.cls. */
parse arg path traitFile schema
db=.py~import("sqlite3")~connect(path)
ignore=db~execute("PRAGMA foreign_keys=ON")
f=.stream~new(schema);f~open("read");ignore=db~executescript(f~charin(1,f~chars));f~close
meta=.json~fromJsonFile(traitFile);n=0
do c over meta["candidates"]
 a=c["traits"]
 fields=.array~of(c["gestureId"],a["rows"],a["handCoverage"],a["sourceHighFraction"],a["rigHighFraction"],a["sourceMeanHeight"],a["rigMeanHeight"],a["sourceWristSpeed"],a["rigWristSpeed"],a["sourceAsymmetry"],a["rigAsymmetry"],a["fingerBendChange"],a["observedFingerTransitions"],a["meanFingerUnitVectorError"],a["meanArmUnitVectorError"],a["meanWristPositionError"],a["maxWristPositionError"],a["highHandLateralReversals"],"wrist-ik/1")
 ignore=db~execute("INSERT OR REPLACE INTO gesture_traits VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",fields);n+=1
end
db~commit
say "Stored" n "gesture trait records"
say db~execute("PRAGMA integrity_check")~fetchone[0]~string
say "FK errors" .py~len(db~execute("PRAGMA foreign_key_check")~fetchall)~string
db~close
::requires "python.cls"
::requires "json.cls"
