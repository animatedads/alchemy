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
 *   libraries/<channel>/           what was learnt, per performer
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
  return "0.1.1"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1.1"
::method module_lastChanged class
  return "2026-12-04"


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

::method init
  expose id displayName kind source uses language consentNote enabled policy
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
  return "0.1.1"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1.1"
::method module_lastChanged class
  return "2026-12-04"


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
  info["learner"] = "performance_slam_learner 0.1"
  .LearnerFiles~writeJson(self~file("stage." || stage || ".done"), info)
  return .true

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

::requires "LearnerKit.cls"
::requires "LearnerLog.cls"
