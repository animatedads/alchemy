/* clock.rex -- where the time comes from: made up, from a start of the host, from the host's clock, from a recording.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2026-12-29. */
numeric digits 20; nl = "0a"x; bad = 0; done = 0
h = "#import <Foundation/Foundation.h>" || nl || "#include <time.h>" || nl
src = h || 'int main(void) { @autoreleasepool { NSDate *a = [NSDate date]; int n = 0; while (-[a timeIntervalSinceNow] < 0.02) n++; printf("%.6f %d ", a.timeIntervalSince1970, n); usleep(3000); printf("%.6f %d", [NSDate date].timeIntervalSince1970, (int)(clock() % 1000)); } return 0; }'
one = h || 'int main(void) { printf("%ld ", (long)time(NULL)); sleep(2); printf("%ld", (long)time(NULL)); return 0; }'
quiet = h || 'int main(void) { return 0; }'
r = go(one); call check "made up", r["output"] r["notes"]~items, "1798113600 1798113602 1"; call check "made up: nothing in the recording", r["recording"]~text~pos(nl"CLOCK") + r["recording"]~text~pos(nl"READINGS"), 0
r = go(one, 1000); call check "a start", r["output"], "1000 1002"; call check "a start: the recording", (r["recording"]~text~pos(nl"CLOCK 1000"nl) > 0) (r["recording"]~text~pos(nl"READINGS") > 0) r["recording"]~confirm(.OcEngine~new), "1 0 1"
r = go(one, "-0.5"); call check "a start before 1970", r["output"], "-1 1"                      /* 1.5, cut */
fake = .Fake~new(5000); r = go(one, , fake); call check "a clock of the host", r["output"] r["notes"]~items fake~waited, "5000 5002 0 2"
b = seconds(); r = go(src, , .OcHostClock~new); e = seconds(); rec = r["recording"]
if arg(1) == "say" then say b r["output"] e
call check "the real clock", r["outcome"] (r["output"]~word(1) >= b - 0.00001 & r["output"]~word(3) <= e + 0.00001) (r["output"]~word(3) - r["output"]~word(1) >= 0.023) r["notes"]~items, "RETURN 1 1 0"
call check "the real clock again, from its recording", rec~confirm(.OcEngine~new) rec~confirm(.OcEngine~new), "1 1"
back = .OcRecording~load(rec~freeze); call check "from a file", back~confirm(.OcEngine~new) (back~text == rec~text), "1 1"
m = r["steps"] % 2; w = rec~at(m); e = .OcEngine~new; rec~prepare(e); e~keepLedger = .true; e~stopAt = m; x = e~run(src); call check "stopped in the middle", words2(x) == words2(w), 1
q = .OcRequest~new(src); q~clockStart = rec~madeFrom["clock"]; q~clockReadings = r["readings"]; x = .OcRecording~read(ocRun(q~string))
call check "as a request, for a µMI", x~final["output"] == r["output"], 1; call check "and that again", x~confirm(.OcEngine~new), 1
q = .OcRequest~new(one); q~clockStart = 77; call check "a request with a start", .OcRecording~read(ocRun(q~string))~final["output"], "77 79"
q = .OcRequest~new(src); q~clockStart = 5; q~clockReadings = "1 2"; x = .OcRecording~read(ocRun(q~string)); k = 0; do n over x~final["notes"]; k = k + (n[1] == "CLOCK_READINGS"); end; call check "readings that do not last", k, 1
do t over .array~of("CLOCK x", "CLOCK 1E30", "READINGS 1 2", "CLOCK 1" || nl || "READINGS 1 -2", "CLOCK 1" || nl || "READINGS a"); call check "refused:" t~makeArray[1], ocRun("OBJC_RUN/1" || nl || t || nl || "SOURCE" .OcRecording~coded(quiet) || nl)~left(14), "OBJC_NOT_RUN/1"; end
d = .OcSession~new(one); d~clockStart = 300; a = d~finish["output"]; d~clockStart = 400; call check "a session", a "|" d~finish["output"], "300 302 | 400 402"
/* every kept program that waits, with the real clock, and then from its recording: the same to the byte */
parse source . . me; here = me~left(me~lastPos("/"))
do dir over .array~of("every", "apple"); call SysFileTree here || dir || "/*.m", "f.", "FO"
  do i = 1 to f.0; t = charin(f.i, 1, chars(f.i)); call stream f.i, "c", "close"; if t~pos("dispatch_") + t~pos("NSTimer") + t~pos("leep") + t~pos("pthread_") = 0 then iterate
    r = go(t, , .OcHostClock~new); call check "again:" f.i~substr(f.i~lastPos("/") + 1), r["outcome"] r["recording"]~confirm(.OcEngine~new), "RETURN 1"; end
end
say done - bad "of" done "clock checks right"; exit bad > 0
go: procedure
  use arg src, start = "", clock = .nil
  e = .OcEngine~new; e~keepJournal = .true; e~clockStart = start; e~clock = clock; return e~run(src)
words2: procedure
  use arg r
  s = r["output"]; do f over r["state"]; do v over f[2]; s = s v[1] v[2]; end; end; return s
seconds: return .OcHostClock~new~now
check: use arg what, got, want
  done = done + 1; if got == want then return; bad = bad + 1; say "WRONG" what || ": wanted" want "got" got; return
::requires "OcRun.cls"
::requires "OcDebug.cls"
::requires "OcClock.cls"
::class Fake
::attribute waited
::method init
  expose t waited
  use arg t; waited = 0
::method now
  expose t
  return t
::method wait
  expose t waited
  use arg s
  t = t + s; waited = waited + s
