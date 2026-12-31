/* t09_alchemyos4.rex ESTATE - AlchemyOS4 (oorexx_as400_platform) as it is published, on the screens and pictures of this
   package, this engine and this Terminal Machine: an RPG IV program draws with GDDM, at a session and over telnet.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
use arg estate
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
dir = SysTempFileName("/tmp/os4-??????"); q = "'"
os4 = "oorexx_as400_platform_v0.1-dev64"
mine = .array~of("oorexx_asm_machine_v0.1-dev76", "oorexx_terminal_machine_v0.22-candidate27")   -- the versions this package is tested with
path = dir"/src:"here"../plugins/screens"; s = .stream~new(estate"/"os4"/integration.json")~~open("read")
do while s~lines > 0                       -- the path AlchemyOS4 asks for, from its own integration.json
  parse value s~lineIn with '"${REPO_ROOT}/packages/' f '"'
  if f == "" | f~pos("/") = 0 & f~pos("ldap") = 0 & f~pos("smtp") = 0 then iterate
  if f~abbrev("oorexx_screen_designer") then iterate
  do m over mine; if f~abbrev(m~left(m~pos("_v"))) then f = m"/src"; end
  if \SysIsFileDirectory(estate"/"f) then do; say "t09: there is no" f; exit 1; end
  path = path":"estate"/"f
end
s~close
address system "cp -r" q || estate"/"os4 || q q || dir || q
if rc \= 0 then exit 1
bad = 0
do t over .array~of("graphics", "platform", "dds", "session", "network")
  address system "cd" q || dir || q "&& REXX_PATH="q || path || q "rexx tests/test_"t".rex"
  if rc \= 0 then bad += 1
end
address system "rm -rf" q || dir || q
say "t09:" word("fine FAILED", 1 + (bad > 0)); exit bad > 0
