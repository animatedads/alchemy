/* Architecture Tom Dyer; implementation ChatGPT.
 * Storage-independent transition for an SMTP-owned delivery journal.
 * All successful results own a new state; no rejected request mutates input.
 * A revision is not an ownership lease: callers MUST serialize admission and
 * commit through the authoritative service. Never publish the result early. */
::options digits 30
::class ImapMembershipTransition public
::method apply class
  use strict arg prior,ids,kind,expected=.nil,changes=.nil
  if kind\=="PROVISION" & kind\=="SNAPSHOT" & kind\=="FLAGS" & kind\=="EXPUNGE" then return self~unavailable
  if ids~class\==.Array then return self~historyChanged
  if ids~items<>ids~size | ids~items>=4294967295 then return self~historyChanged
  if kind=="PROVISION" then do
    if prior\==.nil then return .ImapServerResult~failure("IMAP_MEMBERSHIP_ALREADY_PROVISIONED")
    state=.ImapSmtpMembershipState~new
    oldCount=0
  end
  else do
    if prior==.nil then return self~unavailable
    if prior~class\==.ImapSmtpMembershipState then return self~unavailable
    if \prior~revision~datatype("W") | prior~revision<0 then return self~unavailable
    oldCount=prior~rows~items
    if oldCount<>prior~rows~size then return self~unavailable
    state=.ImapSmtpMembershipState~new(prior~revision)
  end
  if ids~items<oldCount then return self~historyChanged
  seen=.table~new
  do i=1 to ids~items
    id=ids[i]
    if \self~validId(id) then return self~historyChanged
    if seen~hasIndex(id) then return self~historyChanged
    seen[id]=.true
    row=.directory~new; row["ID"]=id
    if i<=oldCount then do
      previous=prior~rows[i]
      if previous~class\==.Directory then return self~unavailable
      if previous["ID"]\==id then return self~historyChanged
      if previous["GONE"]\==.true & previous["GONE"]\==.false then return self~unavailable
      flags=.ImapMailboxFlags~canonical(previous["FLAGS"])
      if flags==.nil then return self~unavailable
      if previous["GONE"] & \flags~hasItem("\Deleted") then return self~unavailable
      row["GONE"]=previous["GONE"]; row["FLAGS"]=flags
    end
    else do
      row["GONE"]=.false; row["FLAGS"]=.array~new
    end
    state~rows~append(row)
  end
  added=ids~items-oldCount
  changed=(added>0 | kind=="PROVISION")
  if kind=="FLAGS" | kind=="EXPUNGE" then do
    if expected==.nil then return self~refresh
    if \expected~datatype("W") then return self~refresh
    if added>0 | state~revision<>expected then return self~refresh
    if changes~class\==.Table then return self~unavailable
    do uid over changes~allIndexes
      if \uid~datatype("W") | uid<1 | uid>state~rows~items then return self~unavailable
      if uid\==(uid+0) then return self~unavailable
      row=state~rows[uid]
      if row["GONE"] then return self~unavailable
      if kind=="FLAGS" then do
        flags=.ImapMailboxFlags~canonical(changes[uid])
        if flags==.nil then return self~unavailable
        if .ImapMailboxFlags~text(flags)\==.ImapMailboxFlags~text(row["FLAGS"]) then do
          row["FLAGS"]=flags; changed=.true
        end
      end
      else do
        if \row["FLAGS"]~hasItem("\Deleted") then return self~unavailable
        row["GONE"]=.true; changed=.true
      end
    end
  end
  if changed then state~revision+=1
  return .ImapServerResult~success(state)
::method validId class private
  use strict arg id
  if id~class\==.String then return .false
  return id<>"" & id\=="." & id\==".." & id~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.")==0
::method unavailable class private
  return .ImapServerResult~failure("IMAP_MEMBERSHIP_UNAVAILABLE")
::method historyChanged class private
  return .ImapServerResult~failure("IMAP_SMTP_HISTORY_CHANGED")
::method refresh class private
  return .ImapServerResult~failure("IMAP_MAILBOX_REFRESH_REQUIRED")
::requires "ImapMembershipTypes.cls"
::requires "ImapServer.cls"
