/* digest_files.rex -- rexxos_umi_ga: file digests for the qualification, through crypto on the Foreign Runtime.
   Architecture: Tom Dyer.  Claude (Opus 5.5), 15 Dec 2026.  Replaces the sha256sum calls of dev1.
     rexx digest_files.rex FILE                 prints the digest
     rexx digest_files.rex FILE EXPECTED        exit 0 if equal, 1 if not
     rexx digest_files.rex --check SUMS         SHA256SUMS format ("digest  ./path"), paths relative to SUMS */
parse arg a b .
d = .GaDigest~new
if a == "--check" then do
  dir = filespec("location", b)
  bad = 0; n = 0
  do line over .stream~new(b)~arrayIn
    if line~strip == "" then iterate
    parse var line want path
    path = path~strip
    if left(path, 2) == "./" then path = substr(path, 3)
    got = d~file(dir || path)
    n = n + 1
    if got == want then say "OK  " path
    else do
      say "FAIL" path got
      bad = bad + 1
    end
  end
  say n "files," bad "mismatched (SHA-256 on the Foreign Runtime: foreign.openssl.crypto)"
  exit bad > 0
end
got = d~file(a)
if b == "" then do
  say got
  exit 0
end
exit got \== b

::requires "ga_digest.cls"
