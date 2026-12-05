/* LearnerIdentity.cls - who is behind each library, kept private.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  5 Dec 2026.
 *
 * libraries/ is what other packages (the Engine) read; work/ stays on
 * Tom's machine.  The product never presents a character as a person
 * (Tom, 5 Dec 2026), so a performer's library is filed under an opaque
 * reference, p-<12 hex>, and its source videos under v-<10 hex>.  The
 * key from names to references is work/identity.json.  It is kept so
 * that provenance can be traced and a person's data deleted on request
 * (learn.rex forget); it is never copied out of work/.
 *
 * A forgotten performer stays in the key under "forgotten" with the date
 * and what was deleted, and no reference: that entry is what stops the
 * person being extracted or learnt again.  The ids of videos deleted
 * with them are kept only as SHA-256 hashes, so they are never fetched
 * again without the key holding their titles.
 */

::class LearnerIdentity public

::method init
  expose path key
  use strict arg workDir
  path = .LearnerFiles~join(workDir, "identity.json")
  if .LearnerFiles~exists(path) then key = .LearnerFiles~readJson(path)
  else do
    key = .directory~new
    key["schema"] = "performance-slam.learner-identity/1"
    key["note"] = "Private: performer and video names to library references. Never copy this file out of work/."
  end
  do section over .array~of("performers", "videos", "forgotten")
    if \key~hasIndex(section) then key[section] = .directory~new
  end
  if \key~hasIndex("forgottenVideos") then key["forgottenVideos"] = .array~new

::method save private
  expose path key
  .LearnerFiles~writeJson(path, key)

/* the opaque reference of a performer, made on first use */
::method performerRef
  expose key
  use strict arg pid
  if self~forgotten(pid) then raise syntax 88.900 array("performer" pid "was forgotten on" key["forgotten"][pid]["at"] "and is not processed again")
  refs = key["performers"]
  if \refs~hasIndex(pid) then do
    refs[pid] = "p-" || self~randomHex(12)
    self~save
  end
  return refs[pid]

/* the reference if one was made, else "" (never makes one) */
::method knownRef
  expose key
  use strict arg pid
  if key["performers"]~hasIndex(pid) then return key["performers"][pid]
  return ""

::method videoRef
  expose key
  use strict arg channelId, videoId
  k = channelId || "/" || videoId
  refs = key["videos"]
  if \refs~hasIndex(k) then do
    refs[k] = "v-" || self~randomHex(10)
    self~save
  end
  return refs[k]

::method forgotten
  expose key
  use strict arg pid
  return key["forgotten"]~hasIndex(pid)

/* every performer of the channel forgotten: nothing to fetch or learn */
::method channelForgotten
  use strict arg channel
  do p over channel~performers
    if \self~forgotten(p~id) then return .false
  end
  return .true

/* performers of the channel not forgotten, other than pid */
::method othersIn
  use strict arg channel, pid
  out = .array~new
  do p over channel~performers
    if p~id == pid then iterate
    if \self~forgotten(p~id) then out~append(p)
  end
  return out

/* forget: the reference goes, a "do not process" entry stays */
::method markForgotten
  expose key
  use strict arg pid, record
  key["forgotten"][pid] = record
  key["performers"]~remove(pid)
  self~save

/* a channel's videos deleted: their references go, their ids are kept
   as hashes so they are never fetched again */
::method forgetVideos
  expose key
  use strict arg channelId, videoIds
  do vid over videoIds
    key["videos"]~remove(channelId || "/" || vid)
    h = self~hashId(vid)
    if key["forgottenVideos"]~index(h) == .nil then key["forgottenVideos"]~append(h)
  end
  self~save

::method videoForgotten
  expose key
  use strict arg vid
  if key["forgottenVideos"]~items = 0 then return .false
  return key["forgottenVideos"]~index(self~hashId(vid)) \== .nil

::method hashId
  use strict arg vid
  r = .HostCommand~runLine("printf %s" .HostCommand~quote(vid) "| sha256sum")
  if \r~ok | r~out~items = 0 then raise syntax 88.900 array("sha256sum failed:" r~lastErr)
  return r~out[1]~word(1)

/* for status: name -> reference, and who is forgotten (on Tom's screen only) */
::method performers
  expose key
  return key["performers"]

::method forgottenList
  expose key
  return key["forgotten"]

::method randomHex private
  use strict arg n
  r = .HostCommand~runLine("od -An -N" || (n + 1) % 2 "-tx1 /dev/urandom")
  if \r~ok then raise syntax 88.900 array("cannot read /dev/urandom:" r~lastErr)
  return r~out~makeString("L", "")~space(0)~left(n)

::method module_version
  return "0.2.1"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.1"
::method module_lastChanged class
  return "2026-12-05"

::requires "LearnerKit.cls"
