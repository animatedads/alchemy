/* check_bundles.rex -- makes every bundle in a temporary folder with bin/umi-bundles.rex and requires every pin to hold;
   checks SHA256SUMS of the published files first.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 16 Dec 2026. */
here=filespec("location", .context~package~name)~strip("T", "/")
pkg=filespec("location", here)~strip("T", "/")
address system "cd '"pkg"' && sha256sum --quiet -c SHA256SUMS"
if rc<>0 then do; say "FAIL SHA256SUMS"; exit 1; end
say "PASS SHA256SUMS: every published file is the one listed"
address system "sha256sum '"pkg"/qemu-umi/qemu-umi'" with output stem q. error stem e.
if word(q.1, 1)\=="42cb90037605aff2fd6cd77ad5e79c02b7938ad849bf92b9d6402de193f9e8b9" then do; say "FAIL qemu-umi is not the frozen baseline's"; exit 1; end
say "PASS qemu-umi is the frozen baseline's binary (42cb90037605aff2...)"
t=value("TMPDIR",,"ENVIRONMENT"); if t=="" then t="/tmp"
out=t"/umi-bundles-check."SysQueryProcess("PID")
address system "rexx '"pkg"/bin/umi-bundles.rex' '"out"'"
r=rc
address system "rm -rf -- '"out"'"
if r<>0 then do; say "FAIL umi-bundles.rex rc" r; exit 1; end
say "PASS all six bundles made, every template identical to its pin"
exit 0
