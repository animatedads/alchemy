/* LearnerRun.cls - run the Learner's stages for a channel.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * stages: ingest -> cuts -> extract -> phones -> learn, each skipping what
 * is already done; tidy applies policy.keepMedia; learn writes the
 * libraries and learn_summary.json, then runs notifyCommand if set;
 * check names every item the stages need ("check your line and your
 * parachute").
 *
 * 0.2.1, 5 Dec 2026: libraries are filed under opaque references
 * (LearnerIdentity), and forget deletes everything learnt from one
 * performer at their request.  Tom's rule: the name may be kept
 * internally, to trace and delete; the product never presents a
 * character as the person.
 */

::class LearnerRun public

::method init
  expose config extractorObject
  /* extractor may be injected (tests: stub detectors, no models) */
  use strict arg config, extractor = .nil
  if extractor \== .nil then extractorObject = extractor

::method channels
  expose config
  use strict arg channelId
  if channelId \== "" then do
    c = config~channel(channelId)
    if c == .nil then raise syntax 88.900 array("no channel" channelId "in config/channels.json")
    return .array~of(c)
  end
  return config~enabledChannels

::method stages
  expose config
  use strict arg command, channel
  /* ingest / all: one video at a time, fetched, verified, fully ingested
     and tidied before the next is fetched (Tom's rule, 4 Dec 2026) */
  if command == "ingest" | command == "all" then ignore = .ChannelIngest~new(config)~run(channel, self)
  if command == "plan" then ignore = .ChannelIngest~new(config)~plan(channel)
  /* the single stages stay available for re-running by hand */
  if "cuts extract phones"~wordPos(command) > 0 then do
    do video over config~videosOf(channel)
      if command == "cuts" then .CutDetector~new(config)~run(video)
      if command == "extract" then if \video~done("EXTRACT") then self~extractor~run(video)
      if command == "phones" then self~aligner~run(video)
      self~finish(video, channel)
    end
  end
  if command == "tidy" then do
    do video over config~videosOf(channel)
      self~tidy(video, channel)
    end
  end
  /* learn is per performer, across channels: learnAll, after every
     channel's videos are ingested (bin/learn.rex) */

::method extractor
  expose config extractorObject
  if var("extractorObject") = 0 then extractorObject = .LandmarkExtractor~new(config)
  return extractorObject

::method aligner
  expose config alignerObject
  if var("alignerObject") = 0 then alignerObject = .PhoneAligner~new(config)
  return alignerObject

/* Called by ChannelIngest for each fetched video, before the next fetch.
 * A failure is that video's: it is logged, its media kept, it is not
 * INGESTED (the next run resumes it), and the channel goes on. */
::method processVideo
  expose config
  use strict arg video, channel
  if video~done("INGESTED") then return .true
  .LearnerLog~progress("INGEST", video~id || ": cuts, landmarks, phones")
  signal on syntax name videoFailed
  ok = .CutDetector~new(config)~run(video)
  if ok then if \video~done("EXTRACT") then self~extractor~run(video)
  if ok then self~aligner~run(video)
  signal off syntax
  return self~finish(video, channel)
videoFailed:
  co = condition("O")
  msg = condition("D")
  if co \== .nil then msg = co["MESSAGE"]
  .LearnerLog~error("INGEST", video~id || ": failed rc=" || rc "line" sigl condition("C") || ":" msg "- media kept, resumed next run")
  return .false

/* INGESTED when cuts, landmarks and phones are all done; then tidy. */
::method finish
  use strict arg video, channel
  if video~done("INGESTED") then return .true
  if \video~done("CUTS") | \video~done("EXTRACT") | \video~done("PHONES") then do
    .LearnerLog~warn("INGEST", video~id || ": not fully ingested (CUTS" video~done("CUTS") "EXTRACT" video~done("EXTRACT") "PHONES" video~done("PHONES") || "); media kept")
    return .false
  end
  info = .directory~new
  /* a half-written piece left by a killed run is not a landmark file */
  call SysFileTree video~file("landmarks_*.part.npz"), "pt.", "FO"
  do i = 1 to pt.0
    call SysFileDelete pt.i
  end
  call SysFileTree video~file("landmarks_*.npz"), "lm.", "FO"
  info["landmarkFiles"] = lm.0
  info["phones"] = .LearnerFiles~readJson(video~file("phones.json"))["phones"]~items
  video~markDone("INGESTED", info)
  .LearnerLog~progress("INGEST", video~id || ": fully ingested (" || lm.0 "landmark file(s)," info["phones"] "phones)")
  self~tidy(video, channel)
  return .true

/* policy.keepMedia false: once a video is INGESTED its picture and sound
 * are deleted at once; only derived data, provenance and the markers
 * stay, and the FETCH marker stops it ever being fetched again.  Local
 * files are links and only the link goes. */
::method tidy
  use strict arg video, channel
  if channel~policy["keepMedia"] = 1 then return
  if \video~done("INGESTED") then return
  media = video~media
  if media \== "" then do
    bytes = .LearnerFiles~size(media)
    call SysFileDelete media
    .LearnerLog~progress("TIDY", video~id || ": media removed," bytes % 1048576 "MiB freed (policy keepMedia false)")
  end
  .LearnerFiles~remove(video~file("audio16k.wav"))

/* export (0.2.3): the learnt libraries, packed for the Engine.
 *   - only libraries/p-<ref>/ folders of performers still in the key:
 *     never a named folder, never a forgotten performer;
 *   - never a performer from a channel marked "private": true;
 *   - a leak check: no performer id, channel id, display name, video id
 *     or local path may appear anywhere in the pack, or nothing is made;
 *   - EXPORT_MANIFEST.json lists each reference's files with SHA-256;
 *   - the export is recorded in the key, so forget can say who holds a
 *     copy.  The archive is work/export/performance_slam_libraries_<stamp>.zip.
 * The identity key, video, audio, landmarks and captions never go. */
::method export
  expose config
  use strict arg seal = .false
  stage = "EXPORT"
  ident = config~identity
  stamp = date("S") || "T" || time("N")~changeStr(":", "")
  base = .LearnerFiles~join(config~workDir, "export")
  root = .LearnerFiles~join(base, "performance_slam_libraries_" || stamp)
  /* two exports in one second must not share a name */
  n = 1
  do while .LearnerFiles~exists(root || ".zip") | .LearnerFiles~isDir(root)
    n += 1
    root = .LearnerFiles~join(base, "performance_slam_libraries_" || stamp || "-" || n)
  end
  libOut = .LearnerFiles~join(root, "libraries")
  .LearnerFiles~mkdirs(libOut)
  /* who may go */
  private = .set~new
  terms = .array~new
  do c over config~allChannels
    if c~private then do p over c~performers
      private~put(p~id)
    end
    terms~append(c~id)
    terms~append(c~displayName)
    do p over c~performers
      terms~append(p~id)
      terms~append(p~displayName)
    end
    do v over config~videosOf(c)
      terms~append(v~id)
    end
  end
  terms~append(config~root)
  terms~append("/home/")
  terms~append("inbox/")
  refs = ident~performers
  profiles = .array~new
  manifestProfiles = .array~new
  heldBack = 0
  notLearnt = 0
  do pid over refs~allIndexes~sort
    ref = refs[pid]
    if private~hasIndex(pid) then do
      heldBack += 1
      iterate
    end
    src = .LearnerFiles~join(config~libraryDir, ref)
    if \.LearnerFiles~isDir(src) then do
      notLearnt += 1
      iterate
    end
    r = .HostCommand~runLine("cp -r" .HostCommand~quote(src) .HostCommand~quote(libOut || "/"))
    if \r~ok then raise syntax 88.900 array("copy failed:" r~lastErr)
    /* 0.2.7: expression events keep the caption words heard at their apex
       for the Learner's own use (reaction to what was heard); the words
       are source material and never leave (Tom, 5 Dec 2026) */
    exprPath = .LearnerFiles~join(.LearnerFiles~join(libOut, ref), "expression_library.json")
    if .LearnerFiles~exists(exprPath) then do
      pj = .LearnerPy~module("json")
      bi = .LearnerPy~module("builtins")
      fh = bi~open(exprPath, "r")
      doc = pj~load(fh)
      fh~close
      stripped = 0
      evs = doc~get("events")
      if evs \== .nil then do i = 0 to .py~len(evs) - 1
        if evs[i]~pop("words", .nil) \== .nil then stripped += 1
      end
      fh = bi~open(exprPath, "w")
      pj~dump(doc, fh)
      fh~close
      .LearnerLog~detail(stage, ref || ": caption words removed from" stripped "expression event(s)")
    end
    mp = .directory~new
    mp["profile"] = ref
    files = .directory~new
    call SysFileTree .LearnerFiles~join(libOut, ref) || "/*", "f.", "FO"
    do i = 1 to f.0
      fd = .directory~new
      fd["bytes"] = .LearnerFiles~size(f.i)
      fd["sha256"] = .LearnerHasher~fileSha256(f.i)
      files[filespec("name", f.i)] = fd
    end
    mp["files"] = files
    sumPath = .LearnerFiles~join(.LearnerFiles~join(libOut, ref), "learn_summary.json")
    if .LearnerFiles~exists(sumPath) then do
      sm = .LearnerFiles~readJson(sumPath)
      do k over .array~of("visemeCoverage", "heldOutMeanR", "expressionEvents", "gestureCandidates", "handShapeCounts", "learner")
        if sm~hasIndex(k) then mp[k] = sm[k]
      end
    end
    manifestProfiles~append(mp)
    profiles~append(ref)
  end
  if profiles~items = 0 then do
    ignore = .LearnerFiles~removeTree(root, base)
    raise syntax 88.900 array("nothing to export: no library under an opaque reference yet (run learn first);" heldBack "private," notLearnt "not learnt")
  end
  /* the leak check, before anything is packed */
  hits = self~leaks(libOut, terms)
  if hits~items > 0 then do
    ignore = .LearnerFiles~removeTree(root, base)
    do h over hits
      .LearnerLog~error(stage, "would leak:" h)
    end
    raise syntax 88.900 array("export refused:" hits~items "identifying string(s) found in the libraries; nothing was packed")
  end
  m = .directory~new
  m["schema"] = "performance-slam.learner-export/1"
  m["at"] = date("S") time("N")
  m["learner"] = "performance_slam_learner 0.2.7"
  m["architecture"] = "Tom Dyer"
  m["coding"] = "Claude (Opus 5.5)"
  m["profiles"] = manifestProfiles
  m["terms"] = "Opaque references only. The Learner keeps the only key. A reference withdrawn at its person's request must be deleted by every recipient; a missing reference in a later export means withdrawn. Private to the Engine: not for public repositories."
  .LearnerFiles~writeJson(.LearnerFiles~join(root, "EXPORT_MANIFEST.json"), m)
  archive = root || ".zip"
  z = .HostCommand~runLine("cd" .HostCommand~quote(base) "&& zip -qr" .HostCommand~quote(filespec("name", archive)) .HostCommand~quote(filespec("name", root)))
  if \z~ok then raise syntax 88.900 array("zip failed:" z~lastErr)
  ignore = .LearnerFiles~removeTree(root, base)
  rec = .directory~new
  rec["at"] = m["at"]
  rec["archive"] = filespec("name", archive)
  rec["sha256"] = .LearnerHasher~fileSha256(archive)
  rec["profiles"] = profiles
  ident~recordExport(rec)
  .LearnerLog~progress(stage, profiles~items "librar(ies) packed," heldBack "private held back," notLearnt "not learnt yet:" archive format(.LearnerFiles~size(archive) / 1048576, , 1) "MB")
  if seal then return self~seal(archive)
  return archive

/* seal (0.2.3): the archive encrypted for a public carrier (GitHub).
 * AES-256-CBC, key from a random 32-byte password by PBKDF2-SHA256,
 * 200000 iterations (openssl enc; any openssl 1.1.1+ or Python's
 * cryptography opens it).  Not zip -P: ZipCrypto falls to a
 * known-plaintext attack, and every library starts with known JSON.
 * Parts of at most 45 MB (GitHub refuses files over 100 MB).  The
 * password is written beside it, mode 600, and must travel by another
 * route (the Rasen Falcon mailbox), never with the parts. */
::method seal
  use strict arg archive
  stage = "EXPORT"
  pw = archive || ".password"
  r = .HostCommand~runLine("umask 077 && openssl rand -hex 32 >" .HostCommand~quote(pw))
  if \r~ok then raise syntax 88.900 array("openssl rand failed:" r~lastErr)
  enc = archive || ".aes"
  r = .HostCommand~runLine("openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 -salt -in" .HostCommand~quote(archive) "-out" .HostCommand~quote(enc) "-pass file:" || .HostCommand~quote(pw))
  if \r~ok then raise syntax 88.900 array("openssl enc failed:" r~lastErr)
  /* prove it opens before anything leaves */
  back = archive || ".check"
  r = .HostCommand~runLine("openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 -in" .HostCommand~quote(enc) "-out" .HostCommand~quote(back) "-pass file:" || .HostCommand~quote(pw) "&& cmp" .HostCommand~quote(back) .HostCommand~quote(archive))
  .LearnerFiles~remove(back)
  if \r~ok then raise syntax 88.900 array("sealed archive does not decrypt to the original:" r~lastErr)
  r = .HostCommand~runLine("split -b 45m -d -a 2" .HostCommand~quote(enc) .HostCommand~quote(enc || ".part"))
  if \r~ok then raise syntax 88.900 array("split failed:" r~lastErr)
  call SysFileDelete enc
  call SysFileTree enc || ".part*", "p.", "FO"
  .LearnerLog~progress(stage, "sealed: AES-256," p.0 "part(s); password in" filespec("name", pw) "(keep it off the carrier)")
  return enc || ".part*"

/* identifying strings found under a folder: an id of four characters or
 * fewer must match as a whole JSON string ("an"), longer ones anywhere,
 * case ignored */
::method leaks
  use strict arg dir, terms
  hits = .array~new
  seen = .set~new
  do t over terms
    if t == "" | seen~hasIndex(t~lower) then iterate
    seen~put(t~lower)
    if t~length <= 4 then pat = "-F" .HostCommand~quote('"' || t || '"')
    else pat = "-Fi" .HostCommand~quote(t)
    r = .HostCommand~runLine("grep -rl" pat "--" .HostCommand~quote(dir))
    do f over r~out
      hits~append("'" || t || "' in" filespec("name", f))
    end
  end
  return hits

/* recaption (0.2.2): a local video ingested without captions gets them
 * from its original file's subtitle track, and its phones are aligned
 * again.  0.2.0/0.2.1 could not read the tracks of Tom's two local
 * videos.  Only local channels: a YouTube video is never fetched twice
 * (Tom's rule).  The audio is made for the run and deleted after it. */
::method recaption
  expose config
  use strict arg channel, again = .false
  stage = "RECAPTION"
  if channel~kind \== "local-dir" then do
    .LearnerLog~progress(stage, channel~id || ": not a local channel; nothing is downloaded again")
    return 0
  end
  ingest = .ChannelIngest~new(config)
  ffmpeg = .HostCommand~quote(config~data["ffmpeg"])
  n = 0
  do video over config~videosOf(channel)
    /* 0.2.4: also when captions are present but the phones were made
       without them (aligned 0), e.g. captions placed by hand */
    hasCues = .VttReader~cuesFor(video)~items > 0
    /* again (0.2.5): align once more, e.g. after dictionary additions */
    if hasCues & again then nop
    else if hasCues & video~done("PHONES") then do
      pm = .LearnerFiles~readJson(video~file("stage.PHONES.done"))
      if pm~hasIndex("aligned") then if pm["aligned"] > 0 then iterate
    end
    else if hasCues then iterate
    prov = video~provenance
    if \prov~hasIndex("originalPath") then iterate
    orig = prov["originalPath"]
    if \.LearnerFiles~exists(orig) then do
      .LearnerLog~warn(stage, video~id || ": original" orig "is gone; cannot read its captions")
      iterate
    end
    if hasCues then nop
    else if \ingest~embeddedCaptions(orig, video~dir) then do
      .LearnerLog~progress(stage, video~id || ": no subtitle track in the original")
      iterate
    end
    wav = video~file("audio16k.wav")
    a = .HostCommand~runLine(ffmpeg "-hide_banner -nostats -loglevel error -y -i" .HostCommand~quote(orig) "-vn -ac 1 -ar 16000" .HostCommand~quote(wav))
    if \a~ok then raise syntax 88.900 array("audio extraction failed:" a~lastErr)
    .LearnerLog~progress(stage, video~id || ":" .VttReader~cuesFor(video)~items "caption cue(s); aligning its phones again")
    ignore = video~clear("PHONES")
    ignore = self~aligner~run(video)
    .LearnerFiles~remove(wav)
    n += 1
  end
  .LearnerLog~progress(stage, channel~id || ":" n "video(s) re-aligned to their captions")
  return n

/* Learn every performer of these channels, once each. */
::method learnAll
  expose config
  use strict arg channels, isolated = .false
  done = .array~new
  failed = .array~new
  do c over channels
    do p over c~performers
      if done~index(p~id) \== .nil then iterate
      if config~identity~forgotten(p~id) then iterate
      done~append(p~id)
      if \isolated then do
        last = self~learnPerformer(p~id)
        iterate
      end
      /* 0.2.7: each performer in its own process.  Two runs died in the
         last performer's learning with no error line: memory held by the
         Python bridge grows over one long process.  A fresh process per
         performer frees it, and a failure costs only that performer. */
      cmd = "rexx" .HostCommand~quote(config~root || "/bin/learn.rex") "learnone" p~id
      address system cmd
      if rc \= 0 then do
        .LearnerLog~error("LEARN", p~id || ": learning process ended rc=" || rc || "; the others continue (rerun: rexx bin/learn.rex learnone" p~id || ")")
        failed~append(p~id)
      end
    end
  end
  if failed~items > 0 then .LearnerLog~warn("LEARN", failed~items "performer(s) not learnt:" failed~makeString("L", " "))
  return done

/* who: a performer id, or a channel (each of its performers, as in 0.1) */
::method learn
  expose config
  use strict arg who
  if \who~isA(.LearnerChannel) then return self~learnPerformer(who)
  path = ""
  do p over who~performers
    if config~identity~forgotten(p~id) then iterate
    path = self~learnPerformer(p~id)
  end
  return path

/* One performer's libraries, under its opaque reference.  What is
 * written here is what ships: no name, channel, title, URL or hash; the
 * sources are the videos' references (the key is work/identity.json). */
::method learnPerformer
  expose config
  use strict arg pid
  stage = "LEARN"
  ident = config~identity
  ref = ident~performerRef(pid)
  sources = config~sourcesFor(pid)
  usesFace = .false
  usesBody = .false
  do src over sources
    if src[1]~usesFace then usesFace = .true
    if src[1]~usesBody then usesBody = .true
  end
  /* 0.2.0 and earlier filed libraries under the name: remove that copy */
  legacy = .LearnerFiles~join(config~libraryDir, pid)
  if .LearnerFiles~removeTree(legacy, config~libraryDir) then .LearnerLog~progress(stage, pid || ": named library folder from an earlier version removed; now" ref)
  out = .LearnerFiles~join(config~libraryDir, ref)
  .LearnerFiles~mkdirs(out)
  summary = .directory~new
  summary["schema"] = "performance-slam.learner-summary/1"
  summary["profile"] = ref
  summary["displayName"] = ref
  summary["identity"] = "opaque reference; the Learner's private key traces it (work/identity.json)"
  summary["learner"] = "performance_slam_learner 0.2.7"
  summary["architecture"] = "Tom Dyer"
  summary["coding"] = "Claude (Opus 5.5)"
  summary["at"] = date("S") time("N")
  vids = .array~new
  do src over sources
    do v over config~videosOf(src[1])
      sv = .directory~new
      sv["source"] = ident~videoRef(src[1]~id, v~id)
      if src[2]~crop \== .nil then sv["crop"] = src[2]~crop
      vids~append(sv)
    end
  end
  summary["sources"] = vids
  if usesFace then do
    corpus = .FaceCorpus~new(config, pid)
    .LearnerLog~progress(stage, pid || ":" corpus~shots~items "shot(s)," format(corpus~minutes, , 1) "minutes")
    vis = .VisemeLearner~new(config)~learn(corpus~shots, ref, ref)
    if vis \== .nil then do
      .LearnerFiles~writeJson(.LearnerFiles~join(out, "viseme_library.json"), vis)
      summary["visemeCoverage"] = vis["coverage"]
    end
    expr = .ExpressionLearner~new(config)~learn(corpus~shots, ref, ref)
    if expr \== .nil then do
      .LearnerFiles~writeJson(.LearnerFiles~join(out, "expression_library.json"), expr)
      summary["expressionEvents"] = expr["events"]~items
      summary["gainReference"] = expr["gainReference"]
    end
    ev = .Evaluator~new(config)~articulation(corpus~shots, ref, ref)
    if ev \== .nil then do
      .LearnerFiles~writeJson(.LearnerFiles~join(out, "articulation_evaluation.json"), ev)
      m = .directory~new
      do k over ev["methods"]~allIndexes
        m[k] = ev["methods"][k]["meanR"]
      end
      summary["heldOutMeanR"] = m
    end
  end
  if usesBody then do
    gest = .GestureSegmenter~new(config)~learn(pid)
    motion = gest["_motion"]
    gest~remove("_motion")
    .LearnerFiles~writeJson(.LearnerFiles~join(out, "gesture_candidates.json"), gest)
    np = .LearnerPy~np
    if motion~items > 0 then np~savez_compressed(.LearnerFiles~join(out, "gesture_motion.npz"), .py~kw(motion))
    summary["gestureCandidates"] = gest["candidates"]~items
    summary["handShapeCounts"] = gest["handShapeCounts"]
  end
  path = .LearnerFiles~join(out, "learn_summary.json")
  .LearnerFiles~writeJson(path, summary)
  .LearnerLog~progress(stage, pid || ": libraries in" out)
  notify = config~data["notifyCommand"]
  if notify \== "" then do
    n = .HostCommand~runLine(notify .HostCommand~quote(path))
    .LearnerLog~progress(stage, "notify rc=" || n~rc)
  end
  return path

/* forget: delete everything learnt from one performer, at their request.
 *   1 in a video shared with performers who stay, who spoke when is
 *     frozen for each of them (credit_<them>_NNN.json), so their
 *     libraries stay right without this performer's face;
 *   2 shared videos: this performer's landmark files are deleted;
 *     videos of this performer alone: the whole channel folder (media
 *     link, captions, phones, shots, landmarks, provenance) is deleted
 *     and the video ids kept only as hashes, so they are never fetched
 *     again;
 *   3 the performer's libraries are deleted (opaque and any named copy);
 *   4 the key keeps a "do not process" entry: the name, the date and
 *     what was deleted, and no reference;
 *   5 lines of the job log naming the performer or a deleted channel or
 *     video are removed;
 *   6 a report for Tom to send is written to work/ and printed.
 * Needs the Python bridge (step 1 reads the shared landmarks). */
::method forget
  expose config
  use strict arg pid
  stage = "FORGET"
  ident = config~identity
  if ident~forgotten(pid) then do
    say "That performer was forgotten on" ident~forgottenList[pid]["at"] || "; nothing more to delete."
    return ""
  end
  sources = config~sourcesFor(pid)
  ref = ident~knownRef(pid)
  if sources~items = 0 & ref == "" & \.LearnerFiles~isDir(.LearnerFiles~join(config~libraryDir, pid)) then raise syntax 88.900 array("no performer" pid "in config/channels.json or the identity key")
  terms = .array~of(pid)
  /* 1 freeze who spoke, for everyone who stays in a shared channel */
  stay = .array~new
  do src over sources
    if \src[1]~usesFace then iterate
    do o over ident~othersIn(src[1], pid)
      if stay~index(o~id) == .nil then stay~append(o~id)
    end
  end
  do oid over stay
    .LearnerLog~progress(stage, "freezing who spoke in shared shots for a performer who stays")
    ignore = .FaceCorpus~new(config, oid, pid)
  end
  /* 2 delete what was derived from this performer */
  files = 0
  bytes = 0
  sharedVideos = 0
  channelsDeleted = .array~new
  do src over sources
    channel = src[1]
    perf = src[2]
    chdir = .LearnerFiles~join(config~workDir, channel~id)
    if ident~othersIn(channel, pid)~items = 0 then do
      /* this performer alone (or only forgotten ones): the whole channel */
      if \.LearnerFiles~isDir(chdir) then iterate
      vids = .array~new
      call SysFileTree .LearnerFiles~join(chdir, "*"), "vd.", "DO"
      do i = 1 to vd.0
        vids~append(filespec("name", vd.i))
      end
      n = self~countFiles(chdir)
      files += n[1]
      bytes += n[2]
      ignore = .LearnerFiles~removeTree(chdir, config~workDir)
      ident~forgetVideos(channel~id, vids)
      channelsDeleted~append(channel~id)
      terms~appendAll(vids)
      terms~append(channel~id)
      if channel~displayName \== channel~id then terms~append(channel~displayName)
    end
    else do video over config~videosOf(channel)
      /* shared: only this performer's landmarks, and their counts */
      if \video~done("CUTS") then iterate
      found = 0
      do shot over video~shots
        lf = perf~landmarkFile(video, shot["index"])
        if \.LearnerFiles~exists(lf) then iterate
        bytes += .LearnerFiles~size(lf)
        call SysFileDelete lf
        files += 1
        found += 1
      end
      if found > 0 then sharedVideos += 1
      if video~done("EXTRACT") then do
        mk = .LearnerFiles~readJson(video~file("stage.EXTRACT.done"))
        do k over mk~allIndexes
          if k~left(pid~length + 1) == pid || "." then mk~remove(k)
        end
        .LearnerFiles~writeJson(video~file("stage.EXTRACT.done"), mk)
      end
    end
    if perf~displayName \== pid then terms~append(perf~displayName)
  end
  /* 3 libraries */
  libs = 0
  do lib over .array~of(ref, pid)
    if lib == "" then iterate
    d = .LearnerFiles~join(config~libraryDir, lib)
    if \.LearnerFiles~isDir(d) then iterate
    n = self~countFiles(d)
    files += n[1]
    bytes += n[2]
    libs += n[1]
    ignore = .LearnerFiles~removeTree(d, config~libraryDir)
  end
  /* 4 the "do not process" entry */
  at = date("S") time("N")
  rec = .directory~new
  rec["at"] = at
  rec["filesDeleted"] = files
  rec["bytesDeleted"] = bytes
  rec["channelsDeleted"] = channelsDeleted~items
  rec["sharedVideosCleared"] = sharedVideos
  rec["by"] = "learn.rex forget (performance_slam_learner 0.2.3)"
  /* copies sent out earlier: the recipient must delete them too */
  exported = .array~new
  if ref \== "" then exported = ident~exportsOf(ref)
  if exported~items > 0 then do
    rec["exportedAs"] = ref
    rec["exportedIn"] = exported
  end
  ident~markForgotten(pid, rec)
  /* 5 the job log */
  scrubbed = self~scrubLog(terms)
  /* 6 the report */
  rpt = .array~new
  rpt~append("Deletion record - performance_slam Learner")
  rpt~append("Date:" date("N") time("N"))
  rpt~append("")
  rpt~append("At the request of the person concerned, everything the Learner had derived")
  rpt~append("from their recordings has been deleted:")
  if channelsDeleted~items > 0 then do
    rpt~append("  - from" channelsDeleted~items "source(s) of their own: face, body and hand movement")
    rpt~append("    data, working copies, captions, speech timings and source records;")
  end
  if sharedVideos > 0 then do
    rpt~append("  - from" sharedVideos "video(s) in which they appear with someone else: their face,")
    rpt~append("    body and hand movement data;")
  end
  rpt~append("  - their learnt movement libraries (" || libs "file(s));")
  rpt~append("  - every line of the job log naming them or those videos (" || scrubbed "line(s)).")
  rpt~append("In all" files "file(s)," format(bytes / 1048576, , 1) "MB.")
  rpt~append("")
  rpt~append("Kept, and why:")
  rpt~append("  - their name on a do-not-process list, with this date, so their recordings")
  rpt~append("    are never analysed again;")
  rpt~append("  - one-way hashes of the deleted video ids, so those videos are never")
  rpt~append("    downloaded again;")
  if sharedVideos > 0 then do
    rpt~append("  - in the shared video(s): the transcript and speech timings, and a record")
    rpt~append("    of which stretches the other person spoke, which belong to the other")
    rpt~append("    person's data. Nothing of their face or movement is kept.")
  end
  rpt~append("No image, voice or likeness of them was ever kept by the Learner.")
  rpt~append("")
  rpt~append("Learner: performance_slam_learner 0.2.1. Architecture: Tom Dyer.")
  rpt~append("Code: Claude (Opus 5.5).")
  rfile = .LearnerFiles~join(config~workDir, "forget_" || pid || "_" || date("S") || ".txt")
  s = .stream~new(rfile)
  s~open("write replace")
  do line over rpt
    s~lineout(line)
  end
  s~close
  do line over rpt
    say line
  end
  say ""
  say "Report saved:" rfile
  say "Remove the performer from config/channels.json; their own source files outside work/ (an inbox copy) are yours to delete."
  if exported~items > 0 then do
    say ""
    say "This performer's library was exported as" ref "in:"
    do e over exported
      say "  " e
    end
    say "Ask every recipient (the Engine) to delete reference" ref || "."
  end
  .LearnerLog~progress(stage, "a performer was forgotten:" files "file(s) deleted; report in work/")
  return rfile

/* files and bytes under a folder, links not followed (a local video is a link) */
::method countFiles
  use strict arg dir
  r = .HostCommand~runLine("find" .HostCommand~quote(dir) "-type f -printf '%s\n' -o -type l -printf '0\n'")
  n = 0
  b = 0
  do line over r~out
    n += 1
    b += line
  end
  return .array~of(n, b)

/* drop job-log lines naming any of the terms (case ignored) */
::method scrubLog
  use strict arg terms
  path = .LearnerLog~logFile
  if path == "" then return 0
  if \.LearnerFiles~exists(path) then return 0
  s = .stream~new(path)
  lines = s~arrayIn
  s~close
  keep = .array~new
  dropped = 0
  do line over lines
    hit = .false
    do t over terms
      if t \== "" then if line~caselessPos(t) > 0 then hit = .true
    end
    if hit then dropped += 1
    else keep~append(line)
  end
  if dropped = 0 then return 0
  tmp = path || ".tmp"
  o = .stream~new(tmp)
  o~open("write replace")
  do line over keep
    o~lineout(line)
  end
  o~close
  r = .HostCommand~runLine("mv -f" .HostCommand~quote(tmp) .HostCommand~quote(path))
  return dropped

/* Check the line and the parachute: every item the stages need. */
::method check
  expose config
  stage = "CHECK"
  bad = 0
  parse version v
  .LearnerLog~progress(stage, "ooRexx:" v)
  do tool over .array~of(config~data["ffmpeg"], config~data["ffmpeg"]~changeStr("ffmpeg", "ffprobe"), config~path(config~data["ytDlp"]))
    r = .HostCommand~runLine(.HostCommand~quote(tool) "-version 2>/dev/null || " .HostCommand~quote(tool) "--version")
    if r~ok & r~out~items > 0 then .LearnerLog~progress(stage, "ok  " tool ":" r~out[1]~left(60))
    else do
      .LearnerLog~error(stage, "missing" tool)
      bad += 1
    end
  end
  .LearnerLog~progress(stage, "python:" value("ORX_PYTHON", , "ENVIRONMENT"))
  do m over .array~of("numpy", "cv2", "mediapipe", "pocketsphinx", "wave", "operator")
    if \self~tryModule(m) then bad += 1
  end
  signal on syntax name failedCheck
  do k over .array~of("face", "pose", "hand")
    p = config~modelPath(k)
    if .LearnerFiles~exists(p) then .LearnerLog~progress(stage, "ok   model" k p)
    else do
      .LearnerLog~error(stage, "model" k "missing:" p "(run setup.sh)")
      bad += 1
    end
  end
  .LearnerLog~progress(stage, "hashing:" .LearnerHasher~method)
  enabled = config~enabledChannels
  .LearnerLog~progress(stage, enabled~items "enabled channel(s):" self~ids(enabled))
  if enabled~items = 0 then .LearnerLog~warn(stage, "no channel enabled yet - fill in url and enabled in config/channels.json")
  .LearnerLog~progress(stage, bad "problem(s)")
  if bad = 0 then return 0
  return 1
failedCheck:
  .LearnerLog~error(stage, "check failed rc=" || rc "line" sigl condition("C") condition("D"))
  return 1

::method tryModule
  use strict arg m
  signal on syntax name noModule
  x = .LearnerPy~module(m)
  ver = ""
  /* PyObject~getattr is the bridge's own method, so ask hasattr first */
  if .py~hasattr(x, "__version__") then ver = x~__version__
  .LearnerLog~progress("CHECK", "ok   python module" m ver)
  return .true
noModule:
  .LearnerLog~error("CHECK", "python module" m "not importable rc=" || rc "line" sigl condition("C") condition("D"))
  return .false

::method ids
  use strict arg channels
  t = ""
  do c over channels
    t = t c~id
  end
  return t~strip

::method module_version
  return "0.2.7"
::method module_lastChanged
  return "2026-12-05"
::method module_version class
  return "0.2.7"
::method module_lastChanged class
  return "2026-12-05"

::requires "LearnerIngest.cls"
::requires "LearnerBody.cls"
::requires "LearnerEvaluate.cls"
