/* Architecture: Tom Dyer | Coding: ChatGPT
   Atomic additive import of supplied reaction database into existing v0.15.
   Never replace the target DB. Refuse source/profile conflicts. */
parse arg config
j=.json~fromJsonFile(config)
os=.py~import("os")
if os~path~isfile(j["target"])~string\=="1" then raise syntax 88.900 array("Target database must exist")
if os~path~isfile(j["incoming"])~string\=="1" then raise syntax 88.900 array("Incoming database must exist")
if os~path~realpath(j["target"])~string==os~path~realpath(j["incoming"])~string then raise syntax 88.900 array("Same database")
db=.py~import("sqlite3")~connect(j["target"],.py~kw("timeout",60))
ignore=db~execute("PRAGMA foreign_keys=ON")
ignore=db~executescript(readAll("schema.sql"))
ignore=db~execute("ATTACH DATABASE ? AS incoming",.array~of(j["incoming"]))
n=db~execute("SELECT count(*) FROM incoming.source")~fetchone[0]~string
match=db~execute("SELECT count(*) FROM incoming.source i JOIN source s ON s.id=i.id")~fetchone[0]~string
if n=0 then raise syntax 88.900 array("No incoming source")
if match=n then do;say "Source already present; no changes";db~close;exit 0;end
if match>0 then raise syntax 88.900 array("Partial source overlap; refusing import")
if db~execute("SELECT 1 FROM incoming.character_profile i JOIN character_profile p ON p.id=i.id LIMIT 1")~fetchone\==.nil then raise syntax 88.900 array("Character profile collision")
if db~execute("SELECT 1 FROM incoming.blend_channel i JOIN blend_channel b ON i.idx=b.idx OR i.name=b.name WHERE i.idx!=b.idx OR i.name!=b.name LIMIT 1")~fetchone\==.nil then raise syntax 88.900 array("Blendshape channel order mismatch")
if db~execute("SELECT 1 FROM incoming.capture_pass WHERE state!='complete' LIMIT 1")~fetchone\==.nil then raise syntax 88.900 array("Incomplete pass")
signal on syntax name failed
ignore=db~executescript("BEGIN IMMEDIATE;"||readAll("code/merge_reactions.sql"))
if db~execute("PRAGMA foreign_key_check")~fetchone\==.nil then raise syntax 88.900 array("Foreign key validation failed")
db~commit;db~close
say "Imported" n "source(s); original data preserved"
exit 0
failed:
 signal off syntax
 say "Import failed:" condition("D")
 db~rollback;db~close;exit 1
readAll: procedure
 use strict arg path
 f=.stream~new(path);f~open("read");s=f~charin(1,f~chars);f~close;return s
::requires "python.cls"
::requires "json.cls"
