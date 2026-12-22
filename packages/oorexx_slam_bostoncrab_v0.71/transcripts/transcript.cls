/* transcript.cls - a YouTube transcript as timed caption objects.         */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */
/*                                                                          */
/* The copied transcript is: "Chapter n: title" lines, a time line (0:07,  */
/* 1:02:15), a spoken-time line ("7 seconds"), then the caption's text, to */
/* "Sync to video time". Each caption keeps its start time and chapter,    */
/* so a topic tracker can use the times and a reader can have plain text:  */
/* each consumer flattens it its own way, as late as possible.             */
/*                                                                          */
/*   t = .YouTubeTranscript~fromFile(path)                                  */
/*   t~captions        -- .Array of Caption: ~start (seconds), ~time,       */
/*                        ~chapter (number), ~text (as transcribed)         */
/*   t~chapters        -- .Array of chapter titles                          */
/*   t~spoken(c)       -- a caption's words without [music], [ __ ] etc.   */
/*   t~storyText       -- the words as one text, a "# title" heading at the */
/*                        first sentence end after each chapter mark        */
/*   t~toJson          -- captions and chapters (json.cls)                  */

::requires 'json.cls'

::class YouTubeTranscript public
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-07"
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-07"
::attribute captions get
::attribute chapters get
::attribute noise get

::method init
  expose captions chapters noise
  captions = .Array~new
  chapters = .Array~new
  noise = .Array~new

::method fromFile class
  use arg path
  t = self~new
  s = .Stream~new(path)
  if s~open('read') \= 'READY:' then return .nil
  lines = s~arrayIn
  s~close
  t~parse(lines)
  return t

::method parse
  expose captions chapters noise
  use arg lines
  cur = .nil
  chap = 0
  prev = ''
  do ln over lines
    ln = ln~strip
    if ln == '' then iterate
    if ln == 'Sync to video time' then iterate
    if ln~left(8) == 'Chapter ' then if ln~pos(':') > 8 then do
      parse var ln 'Chapter ' n ':' title
      if datatype(n, 'W') then do
        chapters~append(title~strip)
        chap = chapters~items
        /* the chapter starts with the next caption; any caption already
           open carries the mark so text can be cut at a sentence end */
        if cur \== .nil then cur~chapterAfter = chap
        iterate
      end
    end
    secs = self~seconds(ln)
    if secs \== '' then do
      cur = .Caption~new(secs, ln, chap)
      captions~append(cur)
      prev = 'time'
      iterate
    end
    /* "7 seconds", "1 minute, 5 seconds": the time read aloud */
    if prev == 'time' then if self~isSpokenTime(ln) then do
      prev = 'spoken'
      iterate
    end
    prev = 'text'
    if cur == .nil then do
      cur = .Caption~new(0, '0:00', chap)
      captions~append(cur)
    end
    cur~add(ln)
  end

/* "0:07" -> 7, "1:02:15" -> 3735, anything else -> '' */
::method seconds
  use arg ln
  if verify(ln, '0123456789:') > 0 then return ''
  if ln~pos(':') = 0 then return ''
  parts = ln~makeArray(':')
  if parts~items > 3 then return ''
  t = 0
  do p over parts
    if \datatype(p, 'W') then return ''
    t = t * 60 + p
  end
  return t

::method isSpokenTime
  use arg ln
  w = ln~translate(' ', ',')
  if w~words = 0 then return .false
  do k = 1 to w~words by 2
    if \datatype(w~word(k), 'W') then return .false
    if wordpos(w~word(k + 1), 'hour hours minute minutes second seconds') = 0 then return .false
  end
  return .true

/* the words of a caption without the transcriber's marks: [music],
   [snorts], [laughter], [ __ ] (a word bleeped out) */
::method spoken
  expose noise
  use arg c
  t = c~text
  do forever
    a = t~pos('[')
    if a = 0 then leave
    z = t~pos(']', a)
    if z = 0 then leave
    noise~append(t~substr(a, z - a + 1))
    t = t~left(a - 1) t~substr(z + 1)
  end
  return t~space

/* one text for a reader. A chapter mark falls where the caption broke,
   often mid-sentence; its "# title" goes at the first sentence end after
   the mark, so no sentence is cut in two. */
::method storyText
  expose captions chapters
  out = .Array~new
  para = ''
  pending = 0
  markAt = 0
  done = 0
  do c over captions
    /* a chapter that starts before any text of its own: heading first */
    if pending = 0 then if c~chapter > done then if para == '' then do
      out~append('# 'chapters[c~chapter])
      done = c~chapter
    end
    para = (para self~spoken(c))~strip
    if pending > 0 then do
      e = self~sentenceEnd(para, markAt)
      if e > 0 then do
        before = para~left(e)~strip
        if before \== '' then out~append(before)
        out~append('# 'chapters[pending])
        done = pending
        para = para~substr(e + 1)~strip
        pending = 0
      end
    end
    if c~chapterAfter > 0 then do
      /* the mark falls after this caption: on a sentence end, cut there */
      if verify(para~right(1), '.?!') = 0 then do
        if para \== '' then out~append(para)
        out~append('# 'chapters[c~chapterAfter])
        done = c~chapterAfter
        para = ''
      end
      else do
        pending = c~chapterAfter
        markAt = para~length
      end
    end
  end
  if para \== '' then out~append(para)
  if pending > 0 then out~append('# 'chapters[pending])
  return out

/* the position of the first ". ", "? " or "! " at or after from (or the
   end of the text if it ends a sentence), 0 if none */
::method sentenceEnd private
  use arg t, from = 1
  if from < 1 then from = 1
  best = 0
  do m over .array~of('. ', '? ', '! ')
    p = t~pos(m, from)
    if p > 0 then if best = 0 | p < best then best = p
  end
  if best = 0 then if verify(t~right(1), '.?!') = 0 then best = t~length
  return best

::method toJson
  expose captions chapters
  d = .Directory~new
  d['schema'] = 'alchemy.transcript.youtube/1'
  d['chapters'] = chapters
  a = .Array~new
  do c over captions
    x = .Directory~new
    x['start'] = c~start
    x['time'] = c~time
    if c~chapter > 0 then x['chapter'] = c~chapter
    x['text'] = c~text
    a~append(x)
  end
  d['captions'] = a
  return .json~toJson(d, .true)

::class Caption public
::method module_version class
  return "0.1"
::method module_lastChanged class
  return "2026-12-07"
::method module_version
  return "0.1"
::method module_lastChanged
  return "2026-12-07"
::attribute start get
::attribute time get
::attribute chapter get
::attribute text get
::attribute chapterAfter
::method init
  expose start time chapter text chapterAfter
  use arg start, time, chapter
  text = ''
  chapterAfter = 0
::method add
  expose text
  use arg ln
  text = (text ln)~strip
::method string
  expose time text
  return time text
