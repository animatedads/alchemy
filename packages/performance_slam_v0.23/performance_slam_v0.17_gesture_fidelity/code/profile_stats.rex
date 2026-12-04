/* Measured channel distributions, not a neutral/rest label. Architecture: Tom Dyer | Coding: ChatGPT */
numeric digits 16
parse arg path
db=.py~import("sqlite3")~connect(path);np=.py~import("numpy")
ignore=db~execute("PRAGMA foreign_keys=ON")
ignore=db~execute("DELETE FROM face_channel_stats")
do p over db~execute("SELECT id FROM character_profile")
 id=p[0]~string
 values=.array~new
 do r over db~execute("SELECT f.weights FROM face_obs f JOIN character_binding b ON b.track_id=f.track_id WHERE b.profile_id=?",.array~of(id))
  values~append(np~frombuffer(.py~box("bytes",r[0]),.py~kw("dtype","<f4")))
 end
 if values~items=0 then iterate
 mat=np~stack(values);q=np~quantile(mat,.array~of(.1,.5,.9),.py~kw("axis",0))
 do i=0 to 51
  ignore=db~execute("INSERT INTO face_channel_stats VALUES(?,?,?,?,?,?)",.array~of(id,i,values~items,q[0,i]~string,q[1,i]~string,q[2,i]~string))
 end
 say id values~items "face observations; 52 channel distributions"
end
db~commit;db~close
::requires "python.cls"
