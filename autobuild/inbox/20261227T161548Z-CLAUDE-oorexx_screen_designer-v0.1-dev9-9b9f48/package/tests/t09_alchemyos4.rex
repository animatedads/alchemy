/* t09_alchemyos4.rex ESTATE - the published AlchemyOS4 with as400/alchemyos4-graphics.patch: an RPG IV program draws with GDDM,
   at a session and over telnet, and what the platform could before it still can.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
use arg estate
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
dir = SysTempFileName("/tmp/os4-??????"); q = "'"
p = here"../plugins/screens"; path = dir"/src:"p
do f over .array~of("nosqlserver_v0.92-dev1", "alchemy_objects_v0.8", "oorexx_crypto_v0.1", "oorexx_asm_machine_v0.1-dev37", "oorexx_oodialog_designer_v0.84", "oorexx_terminal_machine_v0.22-candidate26", "oorexx_queue_fabric_v0.9-dev15")
  if \SysIsFileDirectory(estate"/"f"/src") then do; say "t09: there is no" f; exit 1; end
  path = path":"estate"/"f"/src"
end
address system "cp -r" q || estate"/oorexx_as400_platform_v0.1-dev5"q q || dir || q "&& cd" q || dir || q "&& patch -s -p1 <" q || here"../as400/alchemyos4-graphics.patch"q
if rc \= 0 then do; say "t09: the patch does not fit"; exit 1; end
bad = 0
do t over .array~of("graphics", "platform", "dds", "session", "network")
  address system "cd" q || dir || q "&& REXX_PATH="q || path || q "rexx tests/test_"t".rex"
  if rc \= 0 then bad += 1
end
address system "rm -rf" q || dir || q
say "t09:" word("fine FAILED", 1 + (bad > 0)); exit bad > 0
