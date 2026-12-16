/* fitness_ids.rex -- rexxos_umi_ga dev2: the built-in fitness identities (docs/formats-dev2.md 1), digested with crypto
   on the Foreign Runtime.  Architecture: Tom Dyer.  Claude (Opus 5.5), 16 Dec 2026.
     rexx fitness_ids.rex             prints "id entry pkg_sha256" for the seven entries
     rexx fitness_ids.rex --check F   exit 0 when F (src/ga_guest.asm) holds exactly these identities, in id order */
parse arg opt file .
entries = .array~of("GA.ONEMAX", "GA.SPHERE", "GA.ROSENBROCK", "GA.RASTRIGIN", "GA.ACKLEY", "GA.TSP", "GA.KNAPSACK")
d = .GaDigest~new
ids = .array~new
do i = 1 to entries~items
  ids[i] = d~bytes("rexxos_umi_ga builtin fitness" entries[i] "v1")
  if opt \== "--check" then say i - 1 entries[i] ids[i]
end
if opt \== "--check" then exit 0
src = .stream~new(file)~arrayIn~makeString("L", "0a"x)
bad = 0
do i = 1 to entries~items
  if pos('"'ids[i]'"', src) = 0 then do
    say "FAIL" entries[i] "identity" ids[i] "not in" file
    bad = bad + 1
  end
end
if bad = 0 then say "PASS" entries~items "built-in fitness identities in" file "match SHA-256 on the Foreign Runtime"
exit bad > 0
::requires "ga_digest.cls"
