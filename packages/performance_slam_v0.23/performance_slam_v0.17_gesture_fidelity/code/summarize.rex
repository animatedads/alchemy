/* Architecture: Tom Dyer | Coding: ChatGPT */
parse arg path
db=.py~import("sqlite3")~connect(path,.py~kw("timeout",60))
ignore=db~execute("PRAGMA foreign_keys=ON")
s=.stream~new("schema.sql");s~open("read");ignore=db~executescript(s~charin(1,s~chars));s~close
s=.stream~new("code/summarize.sql");s~open("read");sql=s~charin(1,s~chars);s~close
ignore=db~executescript(sql);db~commit
do r over db~execute("SELECT id,display_name,review_state,gesture_count,body_energy,face_brow_level FROM character_profile ORDER BY id")
 say r~string
end
say "Total candidate gestures:" db~execute("SELECT count(*) FROM gesture_set")~fetchone[0]~string
db~close
::requires "python.cls"
