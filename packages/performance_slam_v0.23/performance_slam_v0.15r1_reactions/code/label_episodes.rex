/* Review labels describe the video's scripted comparison, not a person's inner emotion.
   Architecture: Tom Dyer | Coding: ChatGPT. */
parse arg path
db=.py~import("sqlite3")~connect(path)
ignore=db~execute("PRAGMA foreign_keys=ON")
r=db~execute("SELECT id,duration_ms FROM source WHERE id='40b8265115ce44bb70f26124bea30bf0041317071c21f69c5832f27273d92c8d'")~fetchone
if r==.nil then raise syntax 88.900 array("Reaction source not found")
sha=r[0]~string;finish=r[1]~string
t=db~execute("SELECT start_ms,end_ms FROM scene_transition WHERE source_id=? AND kind='white-flash' ORDER BY peak_score DESC LIMIT 1",.array~of(sha))~fetchone
if t==.nil then raise syntax 88.900 array("No transition; review manually")
a=t[0]~string;b=t[1]~string
/* These two labels are from the supplied video's on-screen setup and
   visual verification of its comparison edit, not inferred emotions. */
provenance="Human-visible setup text and visual review of the dissolve; acted contrast"
ignore=db~execute("INSERT OR IGNORE INTO reaction_episode(source_id,start_ms,end_ms,label,provenance,review_state) VALUES(?,?,?,?,?,'reviewed-script-label')",.array~of(sha,0,a,"expectation",provenance))
ignore=db~execute("INSERT OR IGNORE INTO reaction_episode(source_id,start_ms,end_ms,label,provenance,review_state) VALUES(?,?,?,?,?,'reviewed-script-label')",.array~of(sha,b,finish,"reality",provenance))
ignore=db~execute("UPDATE scene_transition SET review_state='visually-reviewed' WHERE source_id=? AND start_ms=?",.array~of(sha,a));db~commit;db~close
::requires "python.cls"
