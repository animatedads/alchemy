/* Architecture Tom Dyer; implementation ChatGPT.
 * Server-commissioned scope; never construct from unverified client input.
 * Maps one accepted membership engine's object to an isolated Storage name.
 * GridWorld owns buffering, replication and commit; no fallback or I/O here. */
::class ImapScopedMembershipWorld public
::method init
  expose world scope key prefix
  use strict arg world,scope
  if scope~class\==.String then raise syntax 88.900 array("IMAP_SCOPE_INVALID")
  if scope=="" | scope~length>80 | scope~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")<>0 then raise syntax 88.900 array("IMAP_SCOPE_INVALID")
  key="membership."||scope
  prefix="IMAP-SCOPE/1 "||scope||'0a'x
::method read
  expose world key prefix
  use strict arg name
  if name\=="membership" then raise syntax 88.900 array("IMAP_SCOPE_OBJECT_DENIED")
  raw=world~read(key)
  if raw=="" then return ""
  if raw~left(prefix~length)\==prefix then raise syntax 88.900 array("IMAP_SCOPE_BINDING_MISMATCH")
  if raw~length<=prefix~length then raise syntax 88.900 array("IMAP_SCOPE_EMPTY_PAYLOAD")
  return raw~substr(prefix~length+1)
::method write
  expose world key prefix
  use strict arg name,bytes
  if name\=="membership" then raise syntax 88.900 array("IMAP_SCOPE_OBJECT_DENIED")
  if bytes~class\==.String | bytes=="" then raise syntax 88.900 array("IMAP_SCOPE_EMPTY_PAYLOAD")
  return world~write(key,prefix||bytes)
