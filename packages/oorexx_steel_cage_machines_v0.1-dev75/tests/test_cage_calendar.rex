/* test_cage_calendar.rex -- OnCalendar= of systemd against systemd-analyze 255 (tests/fixtures/sh_calendar.txt: BASE seconds, then each
 * specification and its next four moments, BAD or never), and the five fields of cron by what they must give.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-02.
 */
parse source . . me
s = .stream~new(filespec("location", me) || "fixtures/sh_calendar.txt"); l = s~arrayIn; s~close; base = l[1]~word(2); bad = 0; n = 0
do i = 2 to l~items
  parse value l[i] with text "09"x want; c = .CageCalendar~systemd(text); if c == .nil then got = "BAD"; else got = four(c, base); n = n + 1
  if got \== want then do; bad = bad + 1; say "FAIL" text; say "   got " got; say "   want" want; end
end
do x over .array~of("0 3 * * *|2027-01-05 03:00:00,2027-01-06 03:00:00", "*/20 8 * * *|2027-01-04 08:40:00,2027-01-05 08:00:00", "0 0 1,15 * *|2027-01-15 00:00:00,2027-02-01 00:00:00", "30 6 * * mon-fri|2027-01-05 06:30:00,2027-01-06 06:30:00", "0 0 13 * 5|2027-01-08 00:00:00,2027-01-13 00:00:00", -
     "5 4 * * sun|2027-01-10 04:05:00,2027-01-17 04:05:00", "0 12 * * 0,6|2027-01-09 12:00:00,2027-01-10 12:00:00", "0 0 31 feb *|never", "0-10/5 9 4 jan *|2027-01-04 09:00:00,2027-01-04 09:05:00", "60 * * * *|minute", "0 24 * * *|hour", "0 0 0 * *|day-of-month", "0 0 * 13 *|month", "0 0 * * 8|day-of-week", "0 0 * * 7|2027-01-10 00:00:00,2027-01-17 00:00:00")
  parse var x f "|" want; c = .CageCalendar~cron(f); n = n + 1; if c~isA(.String) then got = c; else do; got = four(c, base); parse var got a "," b ","; got = a || copies("," || b, b \== ""); end
  if got \== want then do; bad = bad + 1; say "FAIL cron" f; say "   got " got; say "   want" want; end
end
do x over .array~of("90 90", "5min 300", "1h_30min 5400", "2_days 172800", "1w 604800", "x -", "1.5h 5400"); parse var x a b; n = n + 1; got = .CageTimer~span(a~translate(" ", "_")); if got == "" then got = "-"; if got \= b then do; bad = bad + 1; say "FAIL span" a got b; end; end
if bad = 0 then do; say "PASS test_cage_calendar:" n "calendars"; exit 0; end
say "FAIL test_cage_calendar:" bad "of" n; exit 1
::routine four
  use strict arg c, t
  out = ""; do 4; t = c~next(t); if t == "" then leave; out = out || "," || .ShellTime~format("%F %T", t); end; if out == "" then return "never"; return out~substr(2)
::requires "CageTimers.cls"
