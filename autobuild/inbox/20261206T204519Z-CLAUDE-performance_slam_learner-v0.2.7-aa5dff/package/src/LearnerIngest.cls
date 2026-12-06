/* LearnerIngest.cls - fetch allow-listed sources, one video at a time.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 *
 * Tom's standing rule (4 Dec 2026): fully ingest each video before moving
 * on to download the next, and never download a video twice - leave a
 * done marker, so the media can be removed as soon as it is ingested.
 *
 * ChannelIngest~run(channel, processor)
 *   1 ADOPT   folders fetched by 0.1/0.1.1 get their FETCH marker once the
 *             video on disk is verified (never re-downloaded)
 *   2 RESUME  every fetched video not yet INGESTED is processed first
 *   3 PLAN    the whole source is listed and every candidate checked
 *             (marker anywhere in work/, duration, licence) before the
 *             first download; work/<channel>/ingest_plan.json records it
 *   4 FETCH   one video: download, verify (no partial files, ffprobe
 *             duration within 2 s or 1 % of YouTube's), SHA-256,
 *             provenance.json, stage.FETCH.done; captions separately,
 *             non-fatal.  A failed download leaves nothing behind.
 *   5 INGEST  processor~processVideo(video): cuts, landmarks, phones,
 *             stage.INGESTED.done, then the tidy deletes the media.
 *             Only then the next video is fetched.
 * Sources: youtube-channel, youtube-playlist, youtube-video (one URL),
 * local-dir (a folder of videos, or a single file).  Captions: YouTube's,
 * a name.en.vtt beside a local video, or the video's own subtitle track.
 * Markers are the only authority: a video with stage.FETCH.done in any
 * channel's folder is never fetched again, even after its media is gone.
 *
 * CutDetector  ffmpeg scene scores -> shots.json; mono 16 kHz audio.
 */

::class ChannelIngest public

::method init
  expose config
  use strict arg config

::method run
  expose config
  use strict arg channel, processor = .nil
  stage = "INGEST"
  /* every performer forgotten (0.2.1): nothing is fetched or adopted,
     and the log does not name the channel */
  if config~identity~channelForgotten(channel) then do
    .LearnerLog~progress(stage, "a channel whose every performer is forgotten is skipped (remove it from config/channels.json)")
    return 0
  end
  .LearnerLog~progress(stage, "channel" channel~id "(" || channel~displayName || ")" channel~kind channel~source)
  if channel~consentNote \== "" then .LearnerLog~detail(stage, "consent note:" channel~consentNote)
  .LearnerFiles~mkdirs(.LearnerFiles~join(config~workDir, channel~id))
  self~adopt(channel)
  if processor \== .nil then self~resume(channel, processor)
  select
    when channel~kind == "local-dir" then added = self~ingestLocal(channel, processor)
    when channel~kind~left(8) == "youtube-" then added = self~ingestYoutube(channel, processor)
    otherwise raise syntax 88.900 array("unknown channel kind:" channel~kind)
  end
  .LearnerLog~progress(stage, "channel" channel~id "fetched" added "new video(s)")
  return added

/* 1: a folder with provenance.json but no FETCH marker was fetched by an
 * earlier version.  Verify the video on disk and mark it; never fetch. */
::method adopt
  expose config
  use strict arg channel
  do video over config~videosOf(channel)
    if video~done("FETCH") then iterate
    if video~done("INGESTED") then iterate
    media = video~media
    if media == "" then do
      .LearnerLog~warn("INGEST", video~id || ": provenance but no video on disk and no FETCH marker; not re-fetched (delete the folder to allow a fetch)")
      iterate
    end
    p = video~provenance
    dur = .nil
    if p~hasIndex("durationSec") then dur = p["durationSec"]
    v = self~verify(media, dur)
    if v \== "" then do
      .LearnerLog~warn("INGEST", video~id || ": video on disk fails verification (" || v || "); not marked")
      iterate
    end
    video~ensureMediaProvenance
    info = .directory~new
    info["adopted"] = "verified video from an earlier run"
    info["sha256"] = video~provenance["sha256"]
    video~markDone("FETCH", info)
    .LearnerLog~progress("INGEST", video~id || ": adopted (already downloaded and verified)")
  end

/* 2: finish what is fetched before fetching more */
::method resume
  expose config
  use strict arg channel, processor
  do video over config~videosOf(channel)
    if video~done("FETCH") & \video~done("INGESTED") then do
      .LearnerLog~progress("INGEST", video~id || ": fetched earlier, ingesting before any new download")
      processor~processVideo(video, channel)
    end
  end

/* Is this video id fetched already, in any channel?  The marker decides. */
::method fetchedAnywhere
  expose config
  use strict arg vid
  /* deleted with a forgotten performer: never fetched again (0.2.1) */
  if config~identity~videoForgotten(vid) then return "(forgotten)"
  /* SysFileTree matches wildcards in the last component only, so walk
     the channel folders and test each one */
  call SysFileTree .LearnerFiles~join(config~workDir, "*"), "chd.", "DO"
  do i = 1 to chd.0
    marker = .LearnerFiles~join(.LearnerFiles~join(chd.i, vid), "stage.FETCH.done")
    if SysFileExists(marker) then return .LearnerFiles~join(chd.i, vid)
  end
  return ""

::method fetchedCount
  expose config
  use strict arg channel
  n = 0
  do video over config~videosOf(channel)
    if video~done("FETCH") then n += 1
  end
  return n

::method ingestLocal
  expose config
  use strict arg channel, processor
  stage = "INGEST"
  dir = config~path(channel~source)
  added = 0
  exts = .array~of("mp4", "mkv", "webm", "mov", "m4v")
  /* path: a folder of videos, or one video file */
  if .LearnerFiles~isDir(dir) then call SysFileTree .LearnerFiles~join(dir, "*"), "f.", "FO"
  else if .LearnerFiles~exists(dir) then do
    f.0 = 1
    f.1 = dir
  end
  else do
    .LearnerLog~warn(stage, "local folder or file not found:" dir)
    return 0
  end
  do i = 1 to f.0
    name = filespec("name", f.i)
    ext = name~substr(name~lastPos(".") + 1)~lower
    if exts~index(ext) == .nil then iterate
    vid = self~safeId(name~left(name~lastPos(".") - 1))
    if self~fetchedAnywhere(vid) \== "" then iterate
    vdir = .LearnerFiles~join(.LearnerFiles~join(config~workDir, channel~id), vid)
    .LearnerFiles~mkdirs(vdir)
    link = .HostCommand~runLine("ln -sf" .HostCommand~quote(f.i) .HostCommand~quote(.LearnerFiles~join(vdir, "source." || ext)))
    if \link~ok then raise syntax 88.900 array("link failed:" link~lastErr)
    /* captions beside the video (name.en.vtt or name.vtt) go with it */
    base = f.i~left(f.i~lastPos(".") - 1)
    captions = ""
    do sidecar over .array~of(base || ".en.vtt", base || ".vtt")
      if captions == "" then if .LearnerFiles~exists(sidecar) then captions = sidecar
    end
    if captions \== "" then do
      cl = .HostCommand~runLine("ln -sf" .HostCommand~quote(captions) .HostCommand~quote(.LearnerFiles~join(vdir, "source.en.vtt")))
      if \cl~ok then .LearnerLog~warn(stage, vid || ": captions not linked:" cl~lastErr)
      else .LearnerLog~detail(stage, vid || ": captions" filespec("name", captions))
    end
    if captions == "" then if self~embeddedCaptions(f.i, vdir) then captions = "(subtitle track)"
    p = .directory~new
    p["schema"] = "performance-slam.provenance/1"
    p["channel"] = channel~id
    p["videoId"] = vid
    p["kind"] = "local-file"
    if captions \== "" then p["captions"] = filespec("name", captions)
    p["originalPath"] = f.i
    p["title"] = name
    p["licence"] = "local: " || channel~consentNote
    p["sha256"] = .LearnerHasher~fileSha256(f.i)
    p["hashMethod"] = .LearnerHasher~method
    p["mediaFile"] = "source." || ext
    p["mediaBytes"] = .LearnerFiles~size(f.i)
    p["fetchedAt"] = date("S") time("N")
    .LearnerFiles~writeJson(.LearnerFiles~join(vdir, "provenance.json"), p)
    video = .LearnerVideo~new(channel, vdir)
    info = .directory~new
    info["sha256"] = p["sha256"]
    video~markDone("FETCH", info)
    .LearnerLog~progress(stage, "added" vid "sha256" p["sha256"]~left(16) || "...")
    added += 1
    if processor \== .nil then processor~processVideo(video, channel)
  end
  return added

/* 3 PLAN, then 4 FETCH + 5 INGEST one video at a time */
::method ingestYoutube
  expose config
  use strict arg channel, processor
  plan = self~plan(channel)
  added = 0
  do e over plan["toFetch"]
    video = self~fetchVideo(channel, e)
    if video == .nil then iterate
    added += 1
    if processor \== .nil then processor~processVideo(video, channel)
  end
  return added

::method plan
  expose config
  use strict arg channel
  stage = "PLAN"
  policy = channel~policy
  .LearnerFiles~mkdirs(.LearnerFiles~join(config~workDir, channel~id))
  ytdlp = .HostCommand~quote(config~path(config~data["ytDlp"]))
  /* url: one URL, or a list of them (episodes of a series) */
  urls = channel~source
  if \urls~isA(.Array) then urls = .array~of(urls)
  fixed = .array~new
  do url over urls
    /* a channel's root URL lists its tabs; its uploads are under /videos */
    if channel~kind == "youtube-channel" then if url~pos("/@") > 0 then if url~pos("/videos") = 0 & url~pos("/shorts") = 0 & url~pos("/streams") = 0 then url = url~strip("T", "/") || "/videos"
    fixed~append(url)
  end
  limit = policy["maxVideosPerChannel"]
  have = self~fetchedCount(channel)
  out = .directory~new
  out["schema"] = "performance-slam.ingest-plan/1"
  out["channel"] = channel~id
  out["source"] = fixed
  out["at"] = date("S") time("N")
  out["alreadyFetched"] = have
  out["limit"] = limit
  toFetch = .array~new
  skipped = .array~new
  out["toFetch"] = toFetch
  out["skipped"] = skipped
  if have >= limit then do
    .LearnerLog~progress(stage, channel~id || ":" have "of" limit "videos already fetched; nothing to plan")
    .LearnerFiles~writeJson(.LearnerFiles~join(.LearnerFiles~join(config~workDir, channel~id), "ingest_plan.json"), out)
    return out
  end
  entries = .array~new
  do url over fixed
    .LearnerLog~progress(stage, channel~id || ": listing" url)
    list = .HostCommand~runLine(ytdlp "--sleep-requests 1 --flat-playlist --dump-single-json --playlist-end" (limit - have) * 4 + 8 .HostCommand~quote(url))
    if \list~ok then do
      .LearnerLog~error(stage, "yt-dlp listing failed for" url "rc=" || list~rc list~lastErr)
      iterate
    end
    listing = .json~new~fromJSON(list~out~makeString("L", ""))
    if listing~hasIndex("entries") then do x over listing["entries"]
      entries~append(x)
    end
    else entries~append(listing)
  end
  titleMatch = channel~titleMatch
  do e over entries
    if have + toFetch~items >= limit then leave
    if e == .nil then iterate
    vid = self~safeId(e["id"])
    if titleMatch \== "" then do
      title = ""
      if e~hasIndex("title") then if e["title"] \== .nil then title = e["title"]
      if title~caselessPos(titleMatch) = 0 then do
        self~skip(skipped, vid, "title '" || title || "' lacks '" || titleMatch || "'")
        iterate
      end
    end
    where = self~fetchedAnywhere(vid)
    if where \== "" then do
      self~skip(skipped, vid, "already fetched (" || where || ")")
      iterate
    end
    dur = e["duration"]
    if dur \== .nil then if dur < policy["minDurationSec"] | dur > channel~maxDurationSec then do
      self~skip(skipped, vid, "duration" dur "s outside policy")
      iterate
    end
    videoUrl = "https://www.youtube.com/watch?v=" || e["id"]
    meta = .HostCommand~runLine(ytdlp "--sleep-requests 1 --skip-download --dump-json --no-playlist" .HostCommand~quote(videoUrl))
    if \meta~ok then do
      self~skip(skipped, vid, "metadata failed:" meta~lastErr)
      iterate
    end
    info = .json~new~fromJSON(meta~out~makeString("L", ""))
    licence = ""
    if info~hasIndex("license") then if info["license"] \== .nil then licence = info["license"]
    if policy["requireLicence"] == "creative-commons" & licence~pos("Creative Commons") = 0 then do
      self~skip(skipped, vid, "licence '" || licence || "' is not Creative Commons")
      iterate
    end
    p = .directory~new
    p["videoId"] = vid
    p["youtubeId"] = e["id"]
    p["url"] = videoUrl
    p["title"] = info["title"]
    p["uploader"] = info["uploader"]
    p["channelName"] = info["channel"]
    p["uploadDate"] = info["upload_date"]
    p["durationSec"] = info["duration"]
    p["licence"] = licence
    toFetch~append(p)
    .LearnerLog~detail(stage, "plan" vid info["duration"] || "s:" info["title"])
  end
  .LearnerFiles~writeJson(.LearnerFiles~join(.LearnerFiles~join(config~workDir, channel~id), "ingest_plan.json"), out)
  .LearnerLog~progress(stage, channel~id || ":" toFetch~items "to fetch," skipped~items "skipped," have "already fetched (limit" limit || ")")
  return out

::method skip
  use strict arg skipped, vid, why
  d = .directory~new
  d["videoId"] = vid
  d["reason"] = why
  skipped~append(d)
  .LearnerLog~detail("PLAN", "skip" vid ":" why)

/* 4: one video, verified, or nothing at all */
::method fetchVideo
  expose config
  use strict arg channel, e
  stage = "FETCH"
  policy = channel~policy
  ytdlp = .HostCommand~quote(config~path(config~data["ytDlp"]))
  vid = e["videoId"]
  /* checked again here: a marker may have appeared since the plan */
  if self~fetchedAnywhere(vid) \== "" then return .nil
  vdir = .LearnerFiles~join(.LearnerFiles~join(config~workDir, channel~id), vid)
  self~clean(vdir)
  .LearnerFiles~mkdirs(vdir)
  h = policy["maxHeight"]
  fmt = "bv*[height<=" || h || "][ext=mp4]+ba[ext=m4a]/b[height<=" || h || "][ext=mp4]/b[height<=" || h || "]"
  out = .LearnerFiles~join(vdir, "source.%(ext)s")
  .LearnerLog~progress(stage, vid || ":" e["title"])
  dl = .HostCommand~runLine(ytdlp "--no-playlist --no-progress --no-part --sleep-requests 1 -f" .HostCommand~quote(fmt) "--merge-output-format mp4 -o" .HostCommand~quote(out) .HostCommand~quote(e["url"]))
  if \dl~ok then do
    .LearnerLog~warn(stage, vid || ": download failed (" || dl~lastErr || "); folder removed, will be tried on a later run")
    self~clean(vdir)
    return .nil
  end
  video = .LearnerVideo~new(channel, vdir)
  media = video~media
  problem = "no video file after download"
  if media \== "" then problem = self~verify(media, e["durationSec"])
  if problem \== "" then do
    .LearnerLog~warn(stage, vid || ": verification failed (" || problem || "); folder removed, will be tried on a later run")
    self~clean(vdir)
    return .nil
  end
  /* captions separately: YouTube rate-limits them (HTTP 429), and a
     video without captions is still usable (all-phone recognition) */
  subs = .HostCommand~runLine(ytdlp "--no-playlist --skip-download --sleep-requests 2 --sleep-subtitles 5 --write-auto-subs --write-subs --sub-langs" .HostCommand~quote(policy["subtitleLanguages"]) "--sub-format vtt -o" .HostCommand~quote(out) .HostCommand~quote(e["url"]))
  if \subs~ok then do
    if \self~embeddedCaptions(media, vdir) then .LearnerLog~warn(stage, vid || ": no captions (" || subs~lastErr || "); phones will use all-phone recognition")
  end
  p = .directory~new
  p["schema"] = "performance-slam.provenance/1"
  p["channel"] = channel~id
  p["kind"] = "youtube"
  do k over .array~of("videoId", "url", "title", "uploader", "channelName", "uploadDate", "durationSec", "licence")
    p[k] = e[k]
  end
  p["sha256"] = .LearnerHasher~fileSha256(media)
  p["hashMethod"] = .LearnerHasher~method
  p["mediaFile"] = filespec("name", media)
  p["mediaBytes"] = .LearnerFiles~size(media)
  p["fetchedAt"] = date("S") time("N")
  ver = .HostCommand~runLine(ytdlp "--version")
  p["ytDlpVersion"] = ver~out~makeString("L", "")
  .LearnerFiles~writeJson(.LearnerFiles~join(vdir, "provenance.json"), p)
  info = .directory~new
  info["sha256"] = p["sha256"]
  info["mediaBytes"] = p["mediaBytes"]
  video~markDone("FETCH", info)
  .LearnerLog~progress(stage, vid || ": fetched and verified," p["mediaBytes"] % 1048576 "MiB, sha256" p["sha256"]~left(16) || "..., licence '" || p["licence"] || "'")
  return video

/* "" when the file is a whole video of the expected length.  The header
 * alone is not enough: a truncated MP4 keeps its header and its duration
 * (found by tests/test_ingest_youtube.rex).  So the file is read end to
 * end (demux, no decode) and the video packets actually present must
 * cover at least 98% of duration x frame rate, with no demux errors. */
::method verify
  expose config
  use strict arg media, expectedSec = .nil
  if \.LearnerFiles~exists(media) then return "missing"
  if .LearnerFiles~size(media) = 0 then return "empty file"
  dir = filespec("drive", media) || filespec("path", media)
  call SysFileTree dir || "*.part", "pt.", "FO"
  if pt.0 > 0 then return "partial download present"
  call SysFileTree dir || "*.ytdl", "yt.", "FO"
  if yt.0 > 0 then return "partial download present"
  ffprobe = .HostCommand~quote(config~data["ffmpeg"]~changeStr("ffmpeg", "ffprobe"))
  probe = .HostCommand~runLine(ffprobe "-v error -show_entries format=duration -of default=nw=1:nk=1" .HostCommand~quote(media))
  d = ""
  if probe~ok & probe~out~items > 0 then d = probe~out[1]~strip
  if \datatype(d, "N") then return "ffprobe reads no duration"
  if expectedSec \== .nil then if datatype(expectedSec, "N") then do
    if abs(d - expectedSec) > max(2, expectedSec / 100) then return "duration" format(d, , 1) "s, expected" expectedSec "s"
  end
  count = .HostCommand~runLine(ffprobe "-v error -select_streams v:0 -count_packets -show_entries stream=nb_read_packets,avg_frame_rate -of default=nw=1" .HostCommand~quote(media))
  if count~err~items > 0 then return "demux errors:" count~err[1]
  packets = ""
  rate = ""
  do line over count~out
    parse var line key "=" value
    if key == "nb_read_packets" then packets = value~strip
    if key == "avg_frame_rate" then rate = value~strip
  end
  parse var rate num "/" den
  if \datatype(packets, "W") | \datatype(num, "N") | \datatype(den, "N") then return "cannot count video packets"
  if den = 0 | num = 0 then return "no video frame rate"
  expected = d * num / den
  if packets < expected * 0.98 then return packets "video packets of about" format(expected, , 0) "expected (truncated?)"
  return ""

/* A subtitle track inside the video becomes source.en.vtt when there
 * are no captions yet.  .true when it did. */
::method embeddedCaptions
  expose config
  use strict arg media, vdir
  target = .LearnerFiles~join(vdir, "source.en.vtt")
  if .LearnerFiles~exists(target) then return .true
  ffprobe = .HostCommand~quote(config~data["ffmpeg"]~changeStr("ffmpeg", "ffprobe"))
  probe = .HostCommand~runLine(ffprobe "-v error -select_streams s -show_entries stream=index -of csv=p=0" .HostCommand~quote(media))
  if \probe~ok | probe~out~items = 0 then return .false
  /* 0.2.2: name the encoder.  Tom's ffmpeg would not choose one for a
     mov_text track ("Error opening output files: Invalid argument"),
     so both of his local videos were aligned without captions.  SubRip
     is the fallback: every ffmpeg has it, and it differs from WebVTT
     only in the header and the decimal comma. */
  ff = .HostCommand~quote(config~data["ffmpeg"]) "-hide_banner -loglevel error -y -i" .HostCommand~quote(media) "-map 0:s:0"
  x = .HostCommand~runLine(ff "-c:s webvtt -f webvtt" .HostCommand~quote(target))
  if \x~ok then do
    srt = target || ".srt"
    y = .HostCommand~runLine(ff "-c:s srt -f srt" .HostCommand~quote(srt))
    if \y~ok then do
      .LearnerLog~warn("INGEST", "subtitle track could not be read from" filespec("name", media) "- ffmpeg said:" x~err~makeString("L", " | ") "/ as SubRip:" y~err~makeString("L", " | "))
      .LearnerFiles~remove(target)
      .LearnerFiles~remove(srt)
      return .false
    end
    self~srtToVtt(srt, target)
    .LearnerFiles~remove(srt)
  end
  .LearnerLog~detail("INGEST", filespec("name", media) || ": captions from its subtitle track")
  return .true

/* SubRip to WebVTT: a header, and 00:00:01,600 becomes 00:00:01.600 on
   the timing lines; cue numbers are harmless to VttReader */
::method srtToVtt
  use strict arg srt, vtt
  i = .stream~new(srt)
  lines = i~arrayIn
  i~close
  o = .stream~new(vtt)
  o~open("write replace")
  o~lineout("WEBVTT")
  o~lineout("")
  do line over lines
    if line~pos("-->") > 0 then line = line~changeStr(",", ".")
    o~lineout(line)
  end
  o~close

/* remove a folder that holds no FETCH marker (a failed or partial fetch) */
::method clean
  use strict arg vdir
  if \.LearnerFiles~isDir(vdir) then return
  if .LearnerFiles~exists(.LearnerFiles~join(vdir, "stage.FETCH.done")) then raise syntax 88.900 array("refusing to clean a fetched folder:" vdir)
  r = .HostCommand~runLine("rm -rf" .HostCommand~quote(vdir))
  if \r~ok then .LearnerLog~warn("FETCH", "could not remove" vdir ":" r~lastErr)

::method safeId
  use strict arg text
  ok = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_"
  out = ""
  do i = 1 to text~length
    c = text~substr(i, 1)
    if ok~pos(c) = 0 then c = "_"
    out = out || c
  end
  if out~length > 64 then out = out~left(64)
  return out

::method module_version
  return "0.2.4"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.1"
::method module_lastChanged class
  return "2026-12-05"


::class CutDetector public

::method init
  expose config
  use strict arg config

::method run
  expose config
  use strict arg video
  stage = "CUTS"
  if video~done("CUTS") then return .true
  media = video~media
  if media == "" then do
    .LearnerLog~warn(stage, video~id "has no media (already extracted and removed?)")
    return .false
  end
  ignore = video~ensureMediaProvenance
  ffmpeg = config~data["ffmpeg"]
  ffprobe = ffmpeg~changeStr("ffmpeg", "ffprobe")
  probe = .HostCommand~runLine(ffprobe "-v error -show_entries format=duration -of default=nw=1:nk=1" .HostCommand~quote(media))
  if \probe~ok then raise syntax 88.900 array("ffprobe failed:" probe~lastErr)
  durationText = ""
  if probe~out~items > 0 then durationText = probe~out[1]~strip
  if \datatype(durationText, "N") then do
    .LearnerLog~warn(stage, video~id || ": ffprobe gives no duration ('" || durationText || "') for" filespec("name", media) "- skipped")
    return .false
  end
  durationMs = format(durationText * 1000, , 0)
  threshold = config~setting("cuts", "sceneThreshold")
  minShot = config~setting("cuts", "minShotMs")
  .LearnerLog~progress(stage, video~id "duration" durationMs "ms, scene threshold" threshold)
  scan = .HostCommand~runLine(ffmpeg "-hide_banner -nostats -i" .HostCommand~quote(media) "-vf" .HostCommand~quote("scale=320:-2,select='gt(scene," || threshold || ")',metadata=print:key=lavfi.scene_score") "-an -f null -")
  if \scan~ok then raise syntax 88.900 array("ffmpeg scene scan failed:" scan~lastErr)
  cuts = .array~new
  do line over scan~err
    p = line~pos("pts_time:")
    if p = 0 then iterate
    t = line~substr(p + 9)~word(1)
    if datatype(t, "N") then cuts~append(format(t * 1000, , 0))
  end
  cuts~append(durationMs)
  shots = .array~new
  start = 0
  do c over cuts
    if c - start >= minShot then do
      s = .directory~new
      s["index"] = shots~items + 1
      s["startMs"] = start
      s["endMs"] = c
      shots~append(s)
    end
    start = c
  end
  out = .directory~new
  out["schema"] = "performance-slam.shots/1"
  out["durationMs"] = durationMs
  out["cuts"] = cuts~items - 1
  out["sceneThreshold"] = threshold
  out["minShotMs"] = minShot
  out["shots"] = shots
  .LearnerFiles~writeJson(video~file("shots.json"), out)
  /* 0.2.4: no shot longer than extract.maxShotSec (memory) */
  pieces = video~splitLongShots(1000 * config~settingOr("extract", "maxShotSec", 300))
  if pieces > 0 then .LearnerLog~progress(stage, video~id || ": long shots cut into pieces of at most" config~settingOr("extract", "maxShotSec", 300) "s (+" || pieces || ")")
  shots = video~shots
  wav = video~file("audio16k.wav")
  a = .HostCommand~runLine(ffmpeg "-hide_banner -nostats -loglevel error -y -i" .HostCommand~quote(media) "-vn -ac 1 -ar 16000" .HostCommand~quote(wav))
  if \a~ok then raise syntax 88.900 array("audio extraction failed:" a~lastErr)
  .LearnerLog~progress(stage, video~id || ":" cuts~items - 1 "cut(s)," shots~items "usable shot(s) of at least" minShot "ms")
  video~markDone("CUTS")
  return .true

::method module_version
  return "0.1.2"
::method module_lastChanged
  return "2026-12-04"
::method module_version class
  return "0.1.2"
::method module_lastChanged class
  return "2026-12-04"

::requires "LearnerConfig.cls"
::requires "LearnerLog.cls"
