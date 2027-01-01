/* t14_pub400.rex ESTATE -- the kit for a real IBM i (tests/pub400), run on AlchemyOS4 in PASE by the same scripts.
   What is expected is what AlchemyOS4 says.  Where the real machine says something else, the machine is right.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg estate .
here = filespec("location", .context~package~name); if here~left(1) \== "/" then here = directory()"/"here
os4 = "oorexx_as400_platform_v0.1-dev64"; q = "'"
if \SysIsFileDirectory(estate"/"os4) then do; say "t14: not run, there is no" os4; exit 0; end
path = estate"/"os4"/src"; s = .stream~new(estate"/"os4"/integration.json")~~open("read")
do while s~lines > 0
  parse value s~lineIn with '"${REPO_ROOT}/packages/' f '"'; if f == "" then iterate
  if SysIsFileDirectory(estate"/"f) then path = path":"estate"/"f
end
s~close
out = .array~new; address system "cd" q || estate"/"os4 || q "&& REXX_PATH="q || path || q "rexx" q || here"pub400/rehearse.rex" || q "2>&1" with output using (out)
if rc \= 0 then do; do l over out; say l; end; end; bad = rc \= 0
say "t14:" word("fine FAILED", 1 + bad); exit bad
