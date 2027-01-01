/* test_pam_stacks.rex -- 400 random PAM stacks with jumps, substack and include: the model says what the real libpam said
 * (tests/real/pam_stacks.txt, written by tests/real/record_pam.py). Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; nl = "0a"x; s = .LinuxServer~new("ubuntu2404"); w = s~world; good = 0; bad = 0
s~holds["/usr/lib/x86_64-linux-gnu/security/pam_debug.so"] = "libpam-modules"
who = .directory~new; who["user"] = "root"; who["password"] = ""; who["asker"] = "root"; who["nss"] = .NameService~passwd(s, "root")
text = .GenuineConfigs~read(filespec("location", me) || "real/pam_stacks.txt"); text = text~substr(text~pos("=== "))
do block over (nl || text)~makeArray(nl || "=== ")
  if block == "" then iterate
  l = block~makeArray(nl); want = l[1]; f. = ""
  do i = 2 to l~items; parse value l[i] with "zz-" k ": " x; k = k~upper; f.k = f.k || x || nl; end
  do k over .array~of("A", "B", "C"); ignore = w~file("/etc/pam.d/zz-" || k~lower, f.k); end
  got = .PamStack~new(s, "zz-a")~phase("auth", who)["code"]
  if got == want then good = good + 1
  else do; bad = bad + 1; if bad < 4 then say "  differs: model" got "libpam" want || nl || l~section(2)~makeString("L", nl); end
end
if bad = 0 & good = 400 then do; say "PASS test_pam_stacks:" good "stacks as the real libpam"; exit 0; end
say "FAIL test_pam_stacks:" bad "of" good + bad "differ"; exit 1
::requires "LinuxLab.cls"
