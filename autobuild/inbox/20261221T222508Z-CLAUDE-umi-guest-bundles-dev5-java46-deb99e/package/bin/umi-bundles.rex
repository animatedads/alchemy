#!/usr/bin/env rexx
/* umi-bundles.rex OUTDIR [NAME ...]  --  makes the µMI guest bundles the grid emulator's parent takes
   (GRID_UMI_BANK_BUNDLE, _JAVA_, _PYTHON_, _RUST_, _GA_, _CREXX_) in OUTDIR/NAME: the guest files as published here,
   plus each guest's RAM template, made the way its owner made it and checked against the SHA-256 the parent pins.
   The templates (32 or 40 MiB each, mostly zeros) are not kept in the repository: each is a pure function of its guest
   image, so it is rebuilt here and then proved identical.
     ELF guest: every PT_LOAD segment's file bytes at its physical address (Muse's make_template.py)
     flat image: the image at 0x400000 (the GA package's build, ChatGPT's qualify.py)
   One line per bundle; exit 0 only when every bundle asked for is made and every pin holds.  Nothing is written
   outside OUTDIR.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), grid chat, 16 Dec 2026.  The guests' authors are in README.md. */
parse arg out names
if out=="" then do; say "usage: rexx umi-bundles.rex OUTDIR [bank java python rust ga crexx]"; exit 2; end
if names=="" then names="bank java python rust ga crexx"
here=filespec("location", .context~package~name)~strip("T", "/")     /* .../bin */
pkg=filespec("location", here)~strip("T", "/")                        /* the package folder */
/* name  source-image  how  MiB  template-name  template-sha256 */
spec=.directory~new
spec["bank"]  ="guest.elf64 elf 40 guest-ram-preloaded.bin 2a79c7ff79914507e21a4d938e1c23dc966ace27f43ad62fca293804b4b49bea"
spec["java"]  ="guest.elf64 elf 40 guest-ram-preloaded.bin 722b66f93a9683161c9e093877e49b7f90ff9d33f5b7ec5ab739c9d54f3bc499"
spec["python"]="python-guest.bin flat 40 guest-ram-preloaded.bin fe17837f956ac09dc3ac1b8b61861b5d3ef6053c5fa0f7cc2718cf85abec6049"
spec["rust"]  ="guest.elf64 elf 40 guest-ram-preloaded.bin b3c80fe26dae1b3c3aa57a1ada95fa8b77f2f9842af3edbfdf8afcbb24f305c4"
spec["ga"]    ="ga_umi.bin flat 32 preload.bin 0867b24b2d408779cd10e3a09433154d50aaa12416bb799f5a5d51c41f2f92b4"
spec["crexx"] ="guest.bin flat 40 guest-ram-preloaded.bin 6b2aca81d04adda418de6f361f6ef24d8e2889f9b1428f4303fb4985a1e52829"
call SysMkDir out
if \SysIsFileDirectory(out) then do; say "FAIL cannot make" out; exit 1; end
bad=0
do n over names~makeArray(" ")
  if \spec~hasIndex(n) then do; say "FAIL" n": no such bundle (bank java python rust ga crexx)"; bad+=1; iterate; end
  parse value spec[n] with img how mib tname tsha .
  dst=out"/"n
  address system "rm -rf -- '"dst"' && cp -R -- '"pkg"/"n"' '"dst"'"
  if rc<>0 then do; say "FAIL" n": copy failed"; bad+=1; iterate; end
  r=template(dst"/"img, how, mib, dst"/"tname)
  if r\=="" then do; say "FAIL" n":" r; bad+=1; iterate; end
  s=sha(dst"/"tname)
  if s\==tsha then do; say "FAIL" n":" tname s~left(16) "is not the pinned" tsha~left(16); bad+=1; iterate; end
  say "OK  " n": made" tname "("mib "MiB," how img") =" tsha~left(16)"..., in" dst
end
exit (bad>0)

template: procedure
  use arg src, how, mib, dst
  numeric digits 20
  f=.stream~new(src)
  if f~open("read")\=="READY:" then return "cannot read" src
  data=f~charin(1, f~chars); f~close
  size=mib*1048576
  t=.mutableBuffer~new(copies("00"x, size))
  if how=="flat" then do
    if 4194304+data~length>size then return src "does not fit at 0x400000"
    t~overlay(data, 4194304+1)
  end
  else do
    if data~left(4)\=="7f454c46"x then return src "is not ELF"
    cls=c2d(data~substr(5, 1))
    if cls==1 then do; phoff=le(data, 29, 4); es=le(data, 43, 2); cnt=le(data, 45, 2); end
    else do;       phoff=le(data, 33, 8); es=le(data, 55, 2); cnt=le(data, 57, 2); end
    do i=0 to cnt-1
      p=phoff+i*es+1
      if cls==1 then do; ty=le(data, p, 4); off=le(data, p+4, 4); pa=le(data, p+12, 4); fs=le(data, p+16, 4); end
      else do;       ty=le(data, p, 4); off=le(data, p+8, 8); pa=le(data, p+24, 8); fs=le(data, p+32, 8); end
      if ty\=1 | fs=0 then iterate
      if pa+fs>size | off+fs>data~length then return src "segment" i "is out of bounds"
      t~overlay(data~substr(off+1, fs), pa+1)
    end
  end
  call SysFileDelete dst
  o=.stream~new(dst)
  if o~open("write replace")\=="READY:" then return "cannot write" dst
  o~charout(t~string); o~close
  return ""
le: procedure   /* little-endian unsigned field */
  use arg s, at, n
  return c2d(reverse(s~substr(at, n)))
sha: procedure
  use arg f
  address system "sha256sum -- '"f"'" with output stem o. error stem e.
  if rc<>0 | o.0<1 then return ""
  return word(o.1, 1)
