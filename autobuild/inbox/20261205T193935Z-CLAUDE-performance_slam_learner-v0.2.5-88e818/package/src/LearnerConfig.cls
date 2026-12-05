/* LearnerConfig.cls - configuration, workspace and per-video work items.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * Layout under the package root (all paths in config are relative to it
 * unless absolute or starting with ~):
 *   work/<channel>/<video>/        one video's working set
 *       provenance.json            where it came from, licence, SHA-256
 *       source.mp4                 the media (deleted after extraction
 *                                  unless policy.keepMedia)
 *       audio16k.wav               mono 16 kHz speech for phone alignment
 *       shots.json                 cut detection result
 *       landmarks_NNN.npz          per-shot face/pose/hand tracks
 *       phones.json                phone segments
 *       stage.<NAME>.done          completion markers (JSON)
 *       credit_<performer>_NNN.json who spoke, frozen when a co-performer
 *                                  is forgotten (0.2.1)
 *   work/identity.json             private: names to library references
 *   libraries/<p-ref>/             what was learnt, per performer, under an
 *                                  opaque reference (0.2.1); never a name
 */

::class LearnerConfig public
::attribute root get
::attribute data get
::attribute channels get
::attribute policy get

::method init
  expose root data channels policy
  use strict arg root, configFile = "config/learner.json"
  root = root
  data = .LearnerFiles~readJson(self~path(configFile))
  channelData = .LearnerFiles~readJson(self~path(data["channels"]))
  if channelData["schema"] \== "performance-slam.learner-channels/1" then raise syntax 88.900 array("channels file has the wrong schema:" channelData["schema"])
  policy = channelData["policy"]
  channels = .array~new
  do c over channelData["channels"]
    channels~append(.LearnerChannel~new(c, policy))
  end

/* Resolve a configured path: ~ is HOME, relative is under root. */
::method path
  expose root
  use strict arg p
  if p == "" then return ""
  if p~left(1) == "~" then return value("HOME", , "ENVIRONMENT") || p~substr(2)
  if p~left(1) == "/" then return p
  return .LearnerFiles~join(root, p)

::method section
  expose data
  use strict arg name
  return data[name]

::method setting
  expose data
  use strict arg sectionName, key
  return data[sectionName][key]

/* a setting a user's older learner.json may not have (0.2.4) */
::method settingOr
  expose data
  use strict arg sectionName, key, default
  if \data~hasIndex(sectionName) then return default
  if \data[sectionName]~hasIndex(key) then return default
  return data[sectionName][key]

::method workDir
  expose data
  return self~path(data["workDir"])

::method libraryDir
  expose data
  return self~path(data["libraryDir"])

::method modelPath
  expose data
  use strict arg kind
  return self~path(data["models"][kind])

::method enabledChannels
  expose channels
  out = .array~new
  do c over channels
    if c~enabled then out~append(c)
  end
  return out

/* every channel, enabled or not (export checks them all for leaks) */
::method allChannels
  expose channels
  return channels~copy

/* every performer id learnt from the enabled channels, once each */
::method performerIds
  expose channels
  out = .array~new
  do c over channels
    if \c~enabled then iterate
    do p over c~performers
      if out~index(p~id) == .nil then out~append(p~id)
    end
  end
  return out

/* where a performer appears: an Array of (channel, performer) pairs */
::method sourcesFor
  expose channels
  use strict arg pid
  out = .array~new
  do c over channels
    do p over c~performers
      if p~id == pid then out~append(.array~of(c, p))
    end
  end
  return out

/* the private key from names to library references (LearnerIdentity) */
::method identity
  expose identityObject
  if var("identityObject") = 0 then identityObject = .LearnerIdentity~new(self~workDir)
  return identityObject

::method channel
  expose channels
  use strict arg id
  do c over channels
    if c~id == id then return c
  end
  return .nil

/* Every video already present in the workspace for a channel. */
::method videosOf
  use strict arg channel
  out = .array~new
  dir = .LearnerFiles~join(self~workDir, channel~id)
  if \.LearnerFiles~isDir(dir) then return out
  call SysFileTree .LearnerFiles~join(dir, "*"), "entries.", "DO"
  do i = 1 to entries.0
    /* a folder is a video only once its provenance is written: a failed
       download leaves an empty folder that ingest will retry */
    if .LearnerFiles~exists(.LearnerFiles~join(entries.i, "provenance.json")) then out~append(.LearnerVideo~new(channel, entries.i))
  end
  return out

::method module_version
  return "0.2.4"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.4"
::method module_lastChanged class
  return "2026-12-05"


::class LearnerChannel public
::attribute id get
::attribute displayName get
::attribute kind get
::attribute source get
::attribute uses get
::attribute language get
::attribute consentNote get
::attribute enabled get
::attribute policy get
::attribute performers get
::attribute titleMatch get
::attribute private get

/* the channel's own maximum, else the policy's */
::method maxDurationSec
  expose maxDurationSec policy
  if maxDurationSec \== .nil then return maxDurationSec
  return policy["maxDurationSec"]

::method multiPerformer
  expose performers
  return performers~items > 1

::method init
  expose id displayName kind source uses language consentNote enabled policy maxDurationSec performers titleMatch private
  use strict arg d, policy
  id = d["id"]
  if id == .nil | id == "" then raise syntax 88.900 array("channel without id")
  if id~verify("abcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then raise syntax 88.900 array("channel id must be lower-case letters, digits, - or _:" id)
  displayName = d["displayName"]
  kind = d["kind"]
  source = ""
  if d~hasIndex("url") then source = d["url"]
  if kind == "local-dir" then source = d["path"]
  uses = d["use"]
  language = d["language"]
  consentNote = ""
  if d~hasIndex("consentNote") then consentNote = d["consentNote"]
  enabled = (d["enabled"] = 1)
  if enabled & source == "" then raise syntax 88.900 array("channel" id "is enabled but has no url/path")
  maxDurationSec = .nil
  if d~hasIndex("maxDurationSec") then maxDurationSec = d["maxDurationSec"]
  /* only videos whose title contains this (e.g. one series on a channel) */
  titleMatch = ""
  if d~hasIndex("titleMatch") then titleMatch = d["titleMatch"]
  /* 0.2.3: private material is learnt but never exported */
  private = .false
  if d~hasIndex("private") then private = (d["private"] = 1 | d["private"] == "true")
  /* performers: who is learnt from this channel's videos.  Without the
     field, one performer named as the channel, the whole frame, and the
     landmark files keep their 0.1 names (landmarks_NNN.npz). */
  performers = .array~new
  if d~hasIndex("performers") then do pd over d["performers"]
    performers~append(.LearnerPerformer~new(pd, .true))
  end
  else do
    pd = .directory~new
    pd["id"] = id
    pd["displayName"] = displayName
    performers~append(.LearnerPerformer~new(pd, .false))
  end

::method usesFace
  expose uses
  do u over uses
    if u == "face" then return .true
  end
  return .false

::method usesBody
  expose uses
  do u over uses
    if u == "body" then return .true
  end
  return .false

::method module_version
  return "0.2.4"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.4"
::method module_lastChanged class
  return "2026-12-05"


::class LearnerVideo public
::attribute channel get
::attribute dir get
::attribute id get

::method init
  expose channel dir id
  use strict arg channel, dir
  id = filespec("name", dir)

::method file
  expose dir
  use strict arg name
  return .LearnerFiles~join(dir, name)

::method done
  use strict arg stage
  return .LearnerFiles~exists(self~file("stage." || stage || ".done"))

::method markDone
  use strict arg stage, info = (.directory~new)
  info["stage"] = stage
  info["at"] = date("S") time("N")
  info["learner"] = "performance_slam_learner 0.2.1"
  .LearnerFiles~writeJson(self~file("stage." || stage || ".done"), info)
  return .true

/* 0.2.4: a shot longer than maxMs is cut into equal pieces of at most
 * maxMs, and every shot is numbered again.  Extraction keeps a shot's
 * frames in memory: the first podcast's 86-minute shot, two performers,
 * was killed by the kernel when the second performer's arrays were
 * stacked (Tom's run, 5 Dec 2026, after three hours).  A static split
 * screen has no cuts, so the pieces are artificial; phones are kept by
 * their centre, as at any cut.  Returns the number of shots added. */
::method splitLongShots
  use strict arg maxMs
  path = self~file("shots.json")
  doc = .LearnerFiles~readJson(path)
  out = .array~new
  added = 0
  do s over doc["shots"]
    span = s["endMs"] - s["startMs"]
    n = 1
    if maxMs > 0 & span > maxMs then n = (span + maxMs - 1) % maxMs
    do k = 1 to n
      p = .directory~new
      p["index"] = out~items + 1
      p["startMs"] = s["startMs"] + (k - 1) * span % n
      if k = n then p["endMs"] = s["endMs"]
      else p["endMs"] = s["startMs"] + k * span % n
      out~append(p)
    end
    added += n - 1
  end
  if added = 0 then return 0
  doc["shots"] = out
  doc["maxShotMs"] = maxMs
  .LearnerFiles~writeJson(path, doc)
  return added

::method clear
  use strict arg stage
  .LearnerFiles~remove(self~file("stage." || stage || ".done"))
  return .true

::method provenance
  return .LearnerFiles~readJson(self~file("provenance.json"))

::method shots
  return .LearnerFiles~readJson(self~file("shots.json"))["shots"]

::method media
  /* the source video: source.<video extension> only.  v0.1 took the first
     source.* and so picked the captions (source.en.vtt sorts first). */
  do ext over .array~of("mp4", "mkv", "webm", "mov", "m4v")
    p = self~file("source." || ext)
    if SysFileExists(p) then return p
  end
  return ""

/* v0.1 hashed the captions file as the media.  Record the video's own
 * SHA-256, file name and size, once, and say so in the log. */
::method ensureMediaProvenance
  media = self~media
  if media == "" then return .false
  p = self~provenance
  if p~hasIndex("mediaFile") then return .true
  if p~hasIndex("sha256") then p["sha256Before0_1_1"] = p["sha256"]
  p["sha256"] = .LearnerHasher~fileSha256(media)
  p["hashMethod"] = .LearnerHasher~method
  p["mediaFile"] = filespec("name", media)
  p["mediaBytes"] = .LearnerFiles~size(media)
  .LearnerFiles~writeJson(self~file("provenance.json"), p)
  .LearnerLog~progress("PROVENANCE", self~id || ": media SHA-256 recorded for" p["mediaFile"] (p["mediaBytes"] % 1048576) "MiB:" p["sha256"]~left(16) || "...")
  return .true

::method module_version
  return "0.1.1"
::method module_lastChanged
  return "2026-12-04"

::method module_version class
  return "0.1.1"
::method module_lastChanged class
  return "2026-12-04"


/* One person learnt from a channel: an id (the library's name), and
 * optionally a crop of the frame, as fractions x0 y0 x1 y1, for videos
 * that show more than one person (a split-screen podcast). */
::class LearnerPerformer public
::attribute id get
::attribute displayName get
::attribute crop get
::attribute suffix get

::method init
  expose id displayName crop suffix
  use strict arg d, named
  id = d["id"]
  if id == .nil | id == "" then raise syntax 88.900 array("performer without id")
  if id~verify("abcdefghijklmnopqrstuvwxyz0123456789-_") > 0 then raise syntax 88.900 array("performer id must be lower-case letters, digits, - or _:" id)
  displayName = id
  if d~hasIndex("displayName") then displayName = d["displayName"]
  crop = .nil
  if d~hasIndex("crop") then do
    crop = d["crop"]
    if crop~items \= 4 then raise syntax 88.900 array("performer" id "crop must be [x0, y0, x1, y1] fractions of the frame")
  end
  suffix = ""
  if named then suffix = "_" || id

/* landmark file of a shot for this performer */
::method landmarkFile
  expose suffix
  use strict arg video, shotIndex
  return video~file("landmarks" || suffix || "_" || shotIndex~right(3, "0") || ".npz")

::method module_version
  return "0.2.4"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.4"
::method module_lastChanged class
  return "2026-12-05"

::requires "LearnerKit.cls"
::requires "LearnerLog.cls"
::requires "LearnerIdentity.cls"
