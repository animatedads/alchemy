/* UmiBundle.cls - one package text for a µMI, made from the packages' files.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026, lane
   cornerman-browser. A µMI loads one text of directives and finds no file
   beside it, so the ::requires of files that are in it go; one of a file that
   is not in it stops the making. Lines that hold only a comment go too.
   What a file does when it is loaded, before its first directive, becomes the
   routine umiFirst.                                                        */
::class UmiBundle public
::constant module_version "0.1-dev41"
::constant module_lastChanged "2027-01-02"
/* our browser's name as it is told to sites, read from the bundle's text: the MI
   has no browser in it to ask. tests compare it with .RexxmasBrowser~userAgent */
::method userAgent class
  use strict arg bundle
  parse var bundle . "::class RexxmasBrowser public" own
  parse var own . "module_version" . "return" '"' version '"'
  parse var own . "::constant PRODUCT" '"' product '"'
  if version == "" | product == "" then do; raised = .array~of("the bundle has no browser's name"); raise syntax 93.900 additional (raised); end
  return product || "Browser/" || version "(ooRexx)"
/* web_url, js_engine and web_browser whole; of this package the session only */
::constant OWN "WireFields JsonText CleanText SessionRules SearchRecord BrowserSession"
::method make class
  use strict arg root
  files = .array~new
  do name over .array~of("oorexx_web_url", "oorexx_js_engine", "oorexx_web_browser")
    call SysFileTree root || "/" || name || "_v*", "d.", "DO"
    if d.0 \= 1 then do; raised = .array~of("one folder expected for" name || ", found" d.0); raise syntax 93.900 additional (raised); end
    call SysFileTree d.1 || "/src/*.cls", "f.", "FO"
    do i = 1 to f.0
      if f.i~right(18) \== "ScriptRecorder.cls" then files~append(f.i)
    end
  end
  call SysFileTree root || "/oorexx_cornerman_browser_v*", "d.", "DO"
  if d.0 \= 1 then do; raised = .array~of("one folder expected for oorexx_cornerman_browser, found" d.0); raise syntax 93.900 additional (raised); end
  do name over self~OWN~makeArray(" ")
    files~append(d.1 || "/src/" || name || ".cls")
  end
  files~append(d.1 || "/umi/UmiPolicy.cls")
  files~append(d.1 || "/umi/UmiBrowser.cls")
  inside = .set~new
  do f over files
    inside~put(f~substr(f~lastPos("/") + 1)~lower)
  end
  /* not in it, and known to be the MI's */
  inside~put("webtransport.cls")
  inside~put("webpolicy.cls")
  out = .MutableBuffer~new
  first = .MutableBuffer~new                /* what the files do when they are loaded */
  do f over files
    s = .stream~new(f)
    if s~open("read") \== "READY:" then do; raised = .array~of("cannot read" f); raise syntax 93.900 additional (raised); end
    text = s~charIn(1, s~chars)
    s~close
    resource = 0
    comment = 0
    begun = 0                              /* a ::directive was seen */
    do line over text~makeArray("0a"x)
      bare = line~strip
      if resource then do
        out~append(line, "0a"x)
        if bare == "::END" then resource = 0
        iterate
      end
      if comment then do
        if bare~pos("*/") > 0 then comment = 0
        iterate
      end
      if bare == "" then iterate
      if bare~left(2) == "/*" then do
        if bare~pos("*/") = 0 then comment = 1
        if comment | bare~right(2) == "*/" & bare~countStr("*/") = 1 then iterate
      end
      low = bare~lower
      if low~left(10) == "::requires" then do
        parse var bare . '"' file '"' rest
        if file == "" then parse var bare . "'" file "'" rest
        if rest~strip~lower~left(7) == "library" then do; raised = .array~of("a µMI has no library" file || ":" f); raise syntax 93.900 additional (raised); end
        if \inside~hasIndex(file~lower) then do; raised = .array~of(f "needs" file || ", which is not in the bundle"); raise syntax 93.900 additional (raised); end
        iterate
      end
      if low~left(10) == "::resource" then resource = 1
      line = bare
      if bare~left(2) == "::" then begun = 1
      if begun then out~append(line, "0a"x)
      else first~append(line, "0a"x)
    end
  end
  out~append("::routine umiFirst", "0a"x, first~string)
  return out~string
