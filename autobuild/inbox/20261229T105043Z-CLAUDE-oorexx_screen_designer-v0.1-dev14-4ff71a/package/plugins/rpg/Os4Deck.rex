/* Os4Deck.rex -- reads a job stream of OS/400 into AlchemyOS4 and says what each command answered.
   usage: rexx Os4Deck.rex DECK [ROOT]        ROOT: the folder of a system that is there; without it a new one, removed afterwards
   What it knows of a job stream: //BCHJOB, //DATA FILETYPE(*SRC) with its cards up to //, commands with SRCFILE(QINLINE), //ENDBCHJOB.
   AlchemyOS4 itself has no SBMDBJOB yet; this is the reader in its place.  As400System.cls and what it needs must be on REXX_PATH.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  AlchemyOS4: Claude, lane as400-platform. */
parse arg deck root
s = .stream~new(deck); if s~query("exists") == "" then do; say "there is no deck" deck; exit 2; end
cards = s~arrayIn; s~close
own = root == ""; if own then root = SysTempFileName("/tmp/os4-??????")
os = .As400System~new(root); j = os~newJob("DECK", "QSECOFR")
bad = 0; job = .false; inline = .nil; waiting = .queue~new
if own then do; call do_ "CRTLIB PUNCHED"; call do_ "CHGCURLIB PUNCHED"; end
do l over cards
  if inline \== .nil then do
    if l~strip("T") == "//" then do; waiting~queue(inline); inline = .nil; end
    else inline~append(l)
    iterate
  end
  w = l~word(1)
  select
    when w == "//BCHJOB" then job = .true
    when w == "//ENDBCHJOB" then job = .false
    when w == "//DATA" then inline = .array~new
    when \job | l~strip == "" then nop
    otherwise call command l~strip
  end
end
os~powerDown
if own then address system "rm -rf '"root"'"
exit bad > 0
command:                                   -- SRCFILE(QINLINE) is the next data of the stream: it becomes a member of a source file
  parse arg c
  if c~pos("SRCFILE(QINLINE)") > 0 then do
    if waiting~items = 0 then do; say "no data for:" c; bad += 1; return; end
    parse var c verb . "(" name ")" .
    file = "QINLSRC"
    lib = j~currentLibrary
    if lib~find(file, "*FILE") == .nil then call do_ "CRTSRCPF" file "RCDLEN(112)"
    lib~find(file, "*FILE")~put(name, waiting~pull)
    c = c~changeStr("SRCFILE(QINLINE)", "SRCFILE("file") SRCMBR("name")")
  end
  call do_ c
  return
do_:
  o = j~do(arg(1)); say o~text~strip("B", "0a"x)
  if \o~ok then do; bad += 1; say "*** not done:" arg(1); end
  return
::requires "As400System.cls"
