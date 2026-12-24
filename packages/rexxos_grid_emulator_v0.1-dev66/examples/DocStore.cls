/* DocStore.cls -- a resident service whose documents live in the Storage Fabric (rexxos_grid_emulator v0.1-dev10).
   Architecture: Tom Dyer.  Written by Claude (Opus 5.5), 10 Dec 2026, for the IMAP chat's question (REQ-00009849):
   durable mutable state at two sites without replaying a socket.  Its own state is a counter; each document is a
   named object it reads and writes through world.  No checkpoint, replication, retry or failover code. */
::class DocStore public
::method init
  expose count
  count=0
::attribute state get
  expose count
  return count
::attribute state set
  expose count
  use strict arg count
::method effects
  use strict arg request
  if request~word(1)=="notify" then return "EXTERNAL"
  return "NONE"
::method handle
  expose count
  use strict arg request, world
  parse var request verb doc text
  count+=1
  select
    when verb=="put" then do; world~write(doc, text); return "put" doc text~length; end
    when verb=="append" then do
      old=world~read(doc); new=old; if new\=="" then new=new"0a"x; new=new||text
      world~write(doc, new)
      return "append" doc new~length
    end
    when verb=="get" then do; d=world~read(doc); return "get" doc d~length .CryptoHash~hashString(d, "SHA256")~left(8); end
    when verb=="notify" then do
      d=world~read(doc)
      world~send("digest", doc "has" d~length "bytes")
      world~write("sent."doc, count)                    /* a request can both act outside and write */
      return "sent" doc d~length
    end
    otherwise return "unknown" verb
  end
::requires "crypto.cls"
