#!/usr/bin/env rexx
/* learn.rex - the performance_slam Learner.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  4 Dec 2026.
 * Work stream: Claude - Learner (ingestion, cuts, landmarks, movement
 * segmentation, learning-method evaluation, character libraries).
 * Python side: Josep Maria Blasco's python.cls.  Logging: oorexx_logging.
 *
 * Usage (from the package root, after setup.sh and env.sh):
 *   rexx bin/learn.rex check              every tool, module, model, path
 *   rexx bin/learn.rex status             what is done, per video
 *   rexx bin/learn.rex plan    [channel]  list the source, write the plan, fetch nothing
 *   rexx bin/learn.rex ingest  [channel]  one video at a time: fetch, verify,
 *                                         cuts, landmarks, phones, INGESTED
 *                                         marker, media deleted, next video
 *   rexx bin/learn.rex learn   [channel]  libraries + evaluation
 *   rexx bin/learn.rex all     [channel]  ingest, then learn
 *   rexx bin/learn.rex cuts | extract | phones | tidy [channel]
 *                                         one stage by hand over fetched videos
 *   rexx bin/learn.rex learnone <performer> learn one performer (learn/all run
 *                                         one such process per performer)
 *   rexx bin/learn.rex export             pack the learnt libraries for the Engine:
 *                                         opaque references only, private channels
 *                                         held back, refused if a name would leak
 *   rexx bin/learn.rex export seal        the same, AES-256 sealed in 45 MB parts for
 *                                         GitHub; the password stays in work/export
 *   rexx bin/learn.rex recaption <channel> [again]  a local video ingested
 *                                         without its captions: read them and align;
 *                                         "again" aligns once more (new dictionary words)
 *   rexx bin/learn.rex forget <performer> delete everything learnt from one
 *                                         person, at their request, and print
 *                                         a deletion record to send them
 *   rexx bin/learn.rex selftest           known-answer tests
 * Without a channel id, every enabled channel in config/channels.json.
 */
parse source . . me
root = filespec("drive", me) || filespec("path", me)
root = root~strip("T", "/")
root = root~left(root~lastPos("/") - 1)
parse arg command channelId option .
command = command~lower
if command == "" then command = "help"
.local~learner.root = root
signal on syntax name failed

config = .LearnerConfig~new(root)
logDir = config~workDir
.LearnerFiles~mkdirs(logDir)
.LearnerLog~setup(.LearnerFiles~join(logDir, "learner.log"), .true)
.LearnerHasher~setup(config~path(config~data["cryptoHome"]))
.LearnerLog~progress("RUN", "learn.rex" command channelId "- root" root)

select
  when command == "help" then call help
  when command == "check" then exit .LearnerRun~new(config)~check
  when command == "status" then call status config
  when command == "learnone" then do
    /* one performer, in this process (learnAll starts one per performer) */
    if channelId == "" then do
      say "usage: rexx bin/learn.rex learnone <performer>"
      exit 2
    end
    ignore = .LearnerRun~new(config)~learnPerformer(channelId~lower)
  end
  when command == "export" then do
    archive = .LearnerRun~new(config)~export(channelId~lower == "seal")
    say "Export:" archive
  end
  when command == "recaption" then do
    if channelId == "" then do
      say "usage: rexx bin/learn.rex recaption <local channel>"
      exit 2
    end
    ignore = .LearnerRun~new(config)~recaption(config~channel(channelId), option~lower == "again")
  end
  when command == "forget" then do
    if channelId == "" then do
      say "usage: rexx bin/learn.rex forget <performer>"
      exit 2
    end
    ignore = .LearnerRun~new(config)~forget(channelId~lower)
  end
  when command == "selftest" then do
    ok = .LearnerSelfTest~new(config, root)~run
    if ok then exit 0
    exit 1
  end
  when "plan ingest cuts extract phones tidy learn all"~wordPos(command) > 0 then do
    run = .LearnerRun~new(config)
    channels = run~channels(channelId)
    if channels~items = 0 then do
      .LearnerLog~warn("RUN", "no enabled channel" channelId "- edit config/channels.json")
      exit 2
    end
    do ch over channels
      run~stages(command, ch)
    end
    /* per performer, once each, across every channel it appears in */
    if command == "learn" | command == "all" then ignore = run~learnAll(channels, .true)
  end
  otherwise do
    call help
    exit 2
  end
end
.LearnerLog~progress("RUN", "finished" command)
exit 0

failed:
  say "learn.rex: SYNTAX rc=" || rc "line" sigl condition("C") condition("D")
  co = condition("O")
  if co \== .nil then do
    say "  " co["ERRORTEXT"]
    say "  " co["MESSAGE"]
    .LearnerLog~error("RUN", co["MESSAGE"])
  end
  if co \== .nil then if co~hasIndex("TRACEBACK") then do line over co["TRACEBACK"]
    say "  " line
  end
  exit 1

help:
  say "rexx bin/learn.rex check | status | plan | ingest | learn | all | cuts | extract | phones | tidy | selftest  [channel]"
  say "rexx bin/learn.rex export | recaption <local channel> | forget <performer>"
  return

status: procedure
  use arg config
  do ch over config~channels
    videos = config~videosOf(ch)
    say ch~id "(" || ch~displayName || ")" "enabled=" || ch~enabled videos~items "video(s)"
    do v over videos
      line = "  " v~id~left(24)
      do st over .array~of("FETCH", "CUTS", "EXTRACT", "PHONES", "INGESTED")
        mark = "-"
        if v~done(st) then mark = "done"
        line = line st || "=" || mark~left(5)
      end
      say line
    end
  end
  /* the private key, on this screen only: which library is whose */
  ident = config~identity
  refs = ident~performers
  if refs~items > 0 then do
    say "libraries (private key work/identity.json):"
    do pid over refs~allIndexes~sort
      say "  " pid~left(16) "->" refs[pid]
    end
  end
  gone = ident~forgottenList
  if gone~items > 0 then do
    say "forgotten (never processed again):"
    do pid over gone~allIndexes~sort
      say "  " pid~left(16) gone[pid]["at"]
    end
  end
  return


::requires "LearnerRun.cls"
::requires "LearnerSelfTest.cls"
