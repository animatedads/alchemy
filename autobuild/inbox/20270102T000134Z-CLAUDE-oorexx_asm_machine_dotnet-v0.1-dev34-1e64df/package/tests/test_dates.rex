/* test_dates.rex FILE... - texts of dates and time spans against what .NET wrote and read (tests/witness/dates.cs) (dev27).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The files were made on 1 January 2027: a text without a date or a year means that day. */
parse arg files
if files="" then do; here=.context~package~name; here=here~left(here~lastPos("/")); files=here"dates.net8" here"dates.net11"; end
n=0; bad=0; refused=0; reader=.CilDateText; today=.CilDate~ticks(2027,1,1); kinds=.directory~new
do file over files~makeArray(" ")
  as=8; if file~pos("11")>0 then as=11
  s=.stream~new(file); if s~open("read")\="READY:" then do; say "BROKEN: cannot read" file; exit 2; end
  do line over s~arrayin
    parse var line what culture a b c d .
    if culture=="gb" then culture="en-GB"; else culture=""
    n=n+1; oops=(wordpos(what,"P X Q E")>0)
    select case what
      when "T" then do; given=plain(c); r=reader~text(a,b,given,culture); end
      when "O" then do; given=plain(c); r=reader~text(a,0,given,culture,b); end
      when "S" then do; given=plain(c); r=reader~span(a,given,culture); end
      when "P" then do; given=plain(b); r=reader~parse(given,culture,today,as); end
      when "X" then do; given=plain(b) "["plain(c)"]" a; r=reader~exact(plain(b),plain(c),culture,today,a//8,as); end
      when "Q" then do; given=plain(b); r=reader~spanRead(given); end
      when "E" then do; given=plain(b) "["plain(c)"]"; r=reader~spanExact(plain(b),plain(c)); end
    end
    if what=="P" | what=="X" then if r\==.nil then if r~items>=3 then do
      r=reader~styled(r,a); if r\==.nil then r=r[1]","r[2]
    end
    if r==.nil then do; refused=refused+1; k=kinds[what]; if k==.nil then k=0; kinds[what]=k+1; if .environment~show==.true then say "REFUSED" what given "|" shown(d); iterate; end
    if r~isA(.array) then do
      if r~items=1 then r="!"||c2x("FormatException" r[1]); else if r[1]=="FORMAT" then r="!"||c2x("FormatException" r[2]); else r="!"||c2x(r[1]~substr(r[1]~lastPos(".")+1) r[2])
    end
    else if r=="" then r="-"; else r=c2x(r)
    if r==d then iterate
    bad=bad+1; if bad<=40 then say "FAILED" what culture a "["given"] .NET" shown(d) "here" shown(r)
  end
  s~close
end
t=""; do k over kinds~allIndexes~sort; t=t k kinds[k]; end
say n "random dates and time spans," bad "differ," refused "refused by name:"t
exit bad>0
::routine plain
  use arg h
  if h=="-" then return ""
  return h~x2c
::routine shown
  use arg h
  if h=="-" then return '""'
  if h~left(1)=="!" then return h~substr(2)~x2c
  return '"'h~x2c'"'
::requires "CilDateText.cls"
::options digits 40
