/* Trusted, metadata-only SMTP membership lifecycle authority.
 * SMTP remains the sole owner of immutable message bytes and delivery
 * membership.  Every UID is the original, verified SMTP journal ordinal.
 * The checkpoint adds persistent IMAP flags and expunged tombstones only.
 * Provisioning is explicit; missing, invalid or reordered state fails closed.
 */
::options digits 30
::class ImapMailboxFlags public
::constant supported "\Answered \Flagged \Deleted \Seen \Draft"
::method canonical class
  use strict arg flags
  out=.array~new
  if flags==.nil then return out
  if flags~class\==.Array then return .nil
  do flag over flags
    if flag~class\==.String then return .nil
    found=.false
    do i=1 to words(self~supported)
      name=word(self~supported,i)
      if flag~caselessEquals(name) then do
        if \out~hasItem(name) then out~append(name)
        found=.true
        leave
      end
    end
    if \found then return .nil
  end
  return out~sort
::method text class
  use strict arg flags
  out=""
  do flag over flags; out=strip(out flag); end
  return out
::method parse class
  use strict arg text
  flags=.array~new
  do i=1 to words(text); flags~append(word(text,i)); end
  return self~canonical(flags)
::method modified class
  use strict arg current,operation,requested
  if operation=="FLAGS" then return requested~copy
  out=current~copy
  do flag over requested
    if operation=="+FLAGS" then do
      if \out~hasItem(flag) then out~append(flag)
    end
    else if operation=="-FLAGS" then do
      at=out~index(flag)
      if at<>.nil then out~delete(at)
    end
    else return .nil
  end
  return out~sort

::class ImapSmtpMembershipState public
::attribute revision
::attribute rows get
::method init
  expose revision rows
  use strict arg revision=0,rows=.nil
  if rows==.nil then rows=.array~new
::method visible
  expose rows
  visible=.array~new
  do uid=1 to rows~items
    if \rows[uid]["GONE"] then visible~append(uid)
  end
  return visible

