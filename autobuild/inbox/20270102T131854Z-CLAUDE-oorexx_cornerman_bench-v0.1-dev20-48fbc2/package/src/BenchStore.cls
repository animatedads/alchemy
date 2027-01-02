/* BenchStore.cls - session recipes on the MI's one read-write share.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.
 * One folder for each tenant, named by the tenant in hexadecimal; one file for each session.
 *
 * ooRexx cannot replace a file in one move, so nothing is replaced: each save is a new numbered copy,
 * s7.12 after s7.11, that ends with the line "end"; then the older copy goes.  Reading takes the
 * highest copy that is complete.  A MI lost in the middle of a save leaves the copy before it.       */
::requires "BenchCore.cls"

::class BenchStore public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-24"
::method init
  expose root
  use strict arg root
  if \.File~new(root)~isDirectory then .File~new(root)~makeDirs
::method folder private
  expose root
  use strict arg tenant
  if tenant=="" | tenant~length>100 then call benchRefuse "INTERNAL","not a tenant name"
  return root"/t"c2x(tenant)
::method path private
  use strict arg tenant,sid
  if sid~left(1)\=="s" | \sid~substr(2)~datatype("W") | sid~verify("s0123456789")>0 then call benchRefuse "NOT_FOUND","no session" sid
  return self~folder(tenant)"/"sid
::method newId guarded                     /* a number is never used twice, also after close */
  use strict arg tenant
  f=.File~new(self~folder(tenant))
  if \f~isDirectory then f~makeDirs
  name=self~folder(tenant)"/last"; n=0
  lines=self~read(name)
  if lines\==.nil then n=lines[1]
  n=n+1
  self~write(name,.array~of(n,"end"))
  return "s"n
::method list guarded
  use strict arg tenant
  numbers=.array~new
  f=.File~new(self~folder(tenant))
  if f~isDirectory then do entry over f~list
    parse var entry sid "." copy
    if sid~left(1)\=="s" | \copy~datatype("W") then iterate
    if \numbers~hasItem(sid~substr(2)) then numbers~append(sid~substr(2))
  end
  numbers=numbers~sortWith(.NumericComparator~new)
  out=.array~new
  do n over numbers; out~append("s"n); end
  return out
::method load guarded
  use strict arg tenant,sid
  return self~read(self~path(tenant,sid))
::method save guarded
  use strict arg tenant,sid,lines
  self~write(self~path(tenant,sid),lines)
::method erase guarded
  use strict arg tenant,sid
  name=self~path(tenant,sid)
  do n over self~copies(name)
    if \.File~new(name"."n)~delete then call benchRefuse "INTERNAL","session file not deleted"
  end
::method eraseTenant guarded
  use strict arg tenant
  f=.File~new(self~folder(tenant))
  if \f~isDirectory then return
  do entry over f~list
    x=.File~new(self~folder(tenant)"/"entry)
    if \x~delete then call benchRefuse "INTERNAL","a file of the tenant was not deleted"
  end
  if \f~delete then call benchRefuse "INTERNAL","the tenant's folder was not deleted"
::method copies private                    /* numbers of the copies of a file, highest first */
  use strict arg name
  f=.File~new(name); head=f~name"."; numbers=.array~new
  folder=.File~new(f~parent)
  if folder~isDirectory then do entry over folder~list
    if entry~left(head~length)==head then if entry~substr(head~length+1)~datatype("W") then numbers~append(entry~substr(head~length+1))
  end
  return numbers~sortWith(.InvertingComparator~new(.NumericComparator~new))
::method read private                      /* .nil if there is no complete copy */
  use strict arg name
  do n over self~copies(name)
    s=.stream~new(name"."n)
    if s~open("read")\=="READY:" then call benchRefuse "INTERNAL","cannot read a stored file"
    lines=s~arrayIn; s~close
    if lines~items>0 then if lines[lines~items]=="end" then return lines
  end
  return .nil
::method write private
  use strict arg name,lines
  old=self~copies(name); n=1
  if old~items>0 then n=old[1]+1
  s=.stream~new(name"."n)
  if s~open("write replace")\=="READY:" then call benchRefuse "INTERNAL","cannot write to the store"
  do l over lines
    if s~lineout(l)\=0 then call benchRefuse "INTERNAL","the store did not take the file"
  end
  s~close
  do o over old; .File~new(name"."o)~delete; end
