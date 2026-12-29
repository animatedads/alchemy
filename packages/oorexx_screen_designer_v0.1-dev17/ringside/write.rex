/* write.rex PLUGINS BOOK LINES|CHECK|MD|HTML NAME|TITLE|READER MEMBER... - Ringside's writer at programs with 5250 screens.
   LINES: a file of tool calls, one JSON object a line, as a writer (an LLM) sends them.  CHECK: the book is done again, for a new version of the program.
   MD, HTML: the page, from the book alone; the members are not needed.  With LINES - the calls are read from the input and each is answered at once.
   REXX_PATH: src of Ringside, src of the designer, plugins/rpg, plugins/screens.   SAY=1 shows every answer whole.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
use arg one; a = .syscargs; if a~items < 4 then do; say "usage: rexx write.rex PLUGINS BOOK LINES|-|CHECK|MD|HTML 'NAME|TITLE|READER' MEMBER..."; exit 2; end
bookFile = a[2]; what = a[3]; parse value a[4] with name "|" title "|" reader
if what == "MD" | what == "HTML" then do; p = .RsPrint~new(.RsBook~load(bookFile), .RsProgramSpeech~new(name)); if what == "HTML" then say p~html; else say p~markdown; exit 0; end
members = .array~new; do i = 5 to a~items; f = filespec("name", a[i]); s = .stream~new(a[i]); s~open("read"); members~append(.array~of(f~left(f~lastPos(".") - 1)~upper, f~substr(f~lastPos(".") + 1)~lower, s~charIn(1, s~chars))); s~close; end
.OodUi~use("en"); host = .OodPluginHost~new(a[1]); host~enable("rpg"); target = .RsProgramTarget~new(name, host~plugin("rpg"), members)
if what == "CHECK" then do; book = .RsBook~load(bookFile); o = .RsWriter~new(target, book)~call("check", .directory~new); say o; book~save(bookFile); exit o~pos("FAILED") > 0; end
book = .RsBook~new(name, title, reader); w = .RsWriter~new(target, book, bookFile".journal"); show = value("SAY", , "ENVIRONMENT") \== "" | what == "-"
if what == "-" then s = .input; else do; s = .stream~new(what); s~open("read"); end
signal on notready
do forever
  l = s~lineIn; if l~strip == "" then iterate; c = .json~new~fromJSON(l); o = w~call(c["tool"], c)
  if show then say o; else do; say "->" l~left(150)~strip; if wordPos(c["tool"], "gaps check claims") > 0 then say o; else say "  " o~makeArray("0a"x)[1]~left(200)~strip; end
end
notready: book~save(bookFile); exit 0
::requires "OodPlugins.cls"
::requires "RsProgramTarget.cls"
::requires "RsWriter.cls"
::requires "RsPrint.cls"
