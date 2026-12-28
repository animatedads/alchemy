/* RouteWorkSpec.cls -- SLAM's reading of a raw request, as the work
 * specification Cornerman's provider router takes.
 *
 *  Architecture: Tom Dyer (Cornerman; SLAM reads, never guesses)
 *  Router it feeds: ChatGPT (CmProviderRouter, oorexx_cornerman_provider_gateway
 *                v0.1-dev3), used unchanged; Cornerman's server stays the
 *                authority for zone, keys, grade, cost and the quote.
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-21
 *
 *  from(needs, kinds) answers a Directory with upper-case indexes, the names
 *  CmProviderRouter~plan reads:
 *    MODE        SERVICE (a second opinion is Sleeper Hold's call, not SLAM's)
 *    OPERATION   the first operation of the work
 *    FEATURES    words: TOOLS STRUCTURED_OUTPUT THINKING SEARCH
 *                (names proposed to ChatGPT, REQ-00013625, not yet agreed)
 *    INPUT_BYTES text plus media, only when every medium's size is known;
 *                otherwise left out and SIZE is SERVER: Cornerman's file
 *                store knows the sealed sizes, SLAM does not guess them
 *  and SLAM's own fields, which the router does not read:
 *    OPERATIONS  every operation the request needs, in order (a DAG, flat)
 *    HANG_ON     "" | AMBIGUOUS (several operations, or several media: ask
 *                one narrow question or build the steps) | BELOW_THRESHOLD
 *    WHY         the reading
 *  The server adds TENANT, POLICY_ALLOWED, ZONE, NODE_ZONE, MAX_COST,
 *  MAX_LATENCY, MIN_GRADE, ALLOWED_SERVICES, PREFERRED_SERVICE: SLAM never
 *  sets them.
 */
::requires "RouteSkill.cls"

::class RouteWorkSpec public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method from class
  use strict arg needs, kinds
  w = .directory~new
  w["MODE"] = "SERVICE"
  hang = ""
  why = .array~new

  /* the text operation, from the most demanding kind read */
  textOp = "TEXT"
  top = ""
  if needs["kinds"]~items = 0 then do
    hang = "BELOW_THRESHOLD"
    why~append("no kind read: TEXT assumed")
  end
  else do
    top = needs["kinds"]~sortWith(.KindRank~new(kinds))[1]
    select
      when kinds~reasoning(top) then textOp = "REASON"
      when top == "codechange" then textOp = "CODE"
      when top == "translate" then textOp = "TRANSLATE"
      otherwise textOp = "TEXT"
    end
    why~append("kinds" needs["kinds"]~makeString("L", "+") "-> most demanding" top "->" textOp)
  end

  /* the media operations */
  n = .RouteKinds~norm(needs["instruction"])
  media = .array~new
  if needs["images"] > 0 then do
    if textOp == "TRANSLATE" | .RouteWorkSpec~any(n, "read the text;transcribe the text;what does it say;extract the text;ocr") then media~append("OCR")
    else media~append("VISION")
  end
  if needs["videos"] > 0 then media~append("VIDEO_UNDERSTAND")
  if needs["audio"] > 0 then do
    if .RouteWorkSpec~any(n, "transcribe;transcript;transcription;write down what") then media~append("TRANSCRIBE")
    else media~append("AUDIO_UNDERSTAND")
  end
  if needs["documents"] > 0 then do
    if .RouteWorkSpec~any(n, "extract;fields;table from;fill in") then media~append("DOCUMENT_EXTRACT")
  end

  /* the steps: media first; a text step after it only when the media
     service cannot finish the work itself (TRANSLATE, CODE, after OCR or
     a transcript); a vision or audio model answers TEXT and REASON itself */
  ops = .array~new
  do m over media
    ops~append(m)
  end
  if media~items = 0 then ops~append(textOp)
  else do
    last = media[media~items]
    if wordpos(last, "OCR TRANSCRIBE DOCUMENT_EXTRACT") > 0 then do
      if textOp \== "TEXT" then ops~append(textOp)
    end
    else if wordpos(textOp, "TRANSLATE CODE") > 0 then ops~append(textOp)
  end
  if media~items > 1 then do
    hang = "AMBIGUOUS"
    why~append("several media:" media~makeString("L", " ") "; one question, or one step each")
  end
  if ops~items > 1 & hang == "" then do
    hang = "AMBIGUOUS"
    why~append("several steps:" ops~makeString("L", " ") "; build them as steps or ask")
  end
  w["OPERATION"] = ops[1]
  w["OPERATIONS"] = ops~makeString("L", " ")

  /* features */
  f = ""
  if needs["tools"] then f = f "TOOLS"
  if needs["structured"] then f = f "STRUCTURED_OUTPUT"
  if textOp == "REASON" then f = f "THINKING"
  if needs["live"] then f = f "SEARCH"
  w["FEATURES"] = f~strip

  /* size: only what is known */
  if needs["media_unsized"] = 0 then do
    w["INPUT_BYTES"] = needs["text_bytes"] + needs["media_bytes"]
    w["SIZE"] = "KNOWN"
  end
  else do
    w["SIZE"] = "SERVER"
    why~append(needs["media_unsized"] "medium/media without a size: INPUT_BYTES left to the server")
  end
  w["HANG_ON"] = hang
  w["WHY"] = why~makeString("L", "; ")
  return w

::method any class
  use strict arg n, phrases
  do p over phrases~makeArray(";")
    if .RouteKinds~has(n, p) then return .true
  end
  return .false
