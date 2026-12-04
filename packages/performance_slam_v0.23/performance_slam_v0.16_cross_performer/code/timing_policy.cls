/* Architecture: Tom Dyer | Coding: ChatGPT (GPT-6.2).
   Future live TTS scheduling contract; no audio queue or live synthesizer yet.
   Times are ms in the same monotonic clock. */
::class SlamTimingPolicy public
::attribute lookaheadMs get
::attribute leadMs get
::attribute analysisFutureMs get
::method init
  expose lookaheadMs leadMs analysisFutureMs
  use strict arg lookaheadMs=150, leadMs=45, analysisFutureMs=72
  if lookaheadMs<0 | analysisFutureMs<0 then raise syntax 88.900 array("negative look-ahead/analysis window")
  if lookaheadMs < max(0,leadMs)+analysisFutureMs then raise syntax 88.900 array("look-ahead too short for motion lead and future window")
::method schedule
  expose lookaheadMs leadMs analysisFutureMs
  use strict arg speechPtsMs, originMs=0
  if speechPtsMs<0 then raise syntax 88.900 array("negative speech timestamp")
  d=.directory~new
  d["audioAtMs"]=originMs+speechPtsMs+lookaheadMs
  d["motionAtMs"]=d["audioAtMs"]-leadMs
  d["inputAvailableByMs"]=originMs+speechPtsMs+analysisFutureMs
  d["computeMarginMs"]=d["motionAtMs"]-d["inputAvailableByMs"]
  return d
