/* check_boundaries.rex - the packages are separate, and stay so: each may load
   and name only what is listed for it. Architecture: Tom Dyer (23 Dec 2026:
   "these are all separate and should operate independently"). Code: Claude
   (Opus 5.6). rexx tests/check_boundaries.rex, from the folder that holds the
   packages.                                                                */
allowed = .directory~new           /* package -> the packages it may use */
allowed["oorexx_web_url"] = ""
allowed["oorexx_js_engine"] = ""
allowed["oorexx_web_transport"] = "oorexx_web_url"
allowed["oorexx_web_browser"] = "oorexx_web_url oorexx_js_engine"
allowed["oorexx_browser_panel"] = "oorexx_web_url oorexx_web_browser oorexx_web_transport"
allowed["oorexx_cornerman_browser"] = "oorexx_web_url oorexx_web_browser oorexx_web_transport oorexx_js_engine"
home = .directory~new              /* class -> package */
texts = .directory~new
do name over allowed~allIndexes
  drop f.
  call SysFileTree name || "_v*", "d.", "DO"
  if d.0 \= 1 then call failed "one folder expected for" name || ", found" d.0
  files = .array~new
  do ext over .array~of("cls", "rex")
    call SysFileTree d.1 || "/*." || ext, "f.", "FOS"
    do i = 1 to f.0
      if f.i~pos("/tests/") + f.i~pos("/ooDialog/") + f.i~pos("/examples/") > 0 then iterate
      /* it stands for the transport's class of that name inside a µMI, where no transport is */
      if f.i~pos("/umi/UmiPolicy.cls") > 0 then iterate
      files~append(f.i)
    end
  end
  texts[name] = files
  do file over files
    do line over .stream~new(file)~arrayIn
      if line~left(7) == "::class" then home[line~word(2)~upper] = name
    end
  end
end
bad = 0
checked = 0
do name over allowed~allIndexes~sort
  do file over texts[name]
    checked = checked + 1
    text = " " || strippedOf(.stream~new(file)~arrayIn)~upper || " "
    do c over home~allIndexes
      owner = home[c]
      if owner == name then iterate
      if wordpos(owner, allowed[name]) > 0 then iterate
      p = text~pos("." || c)
      do while p > 0
        before = text~substr(p - 1, 1)
        after = text~substr(p + c~length + 1, 1)
        if \before~datatype("A") & before \== "_" & before \== "]" & before \== ")" & before \== '"' & \after~datatype("A") & after \== "_" & after \== "." then do
          say "FAIL" file "uses" c "of" owner
          bad = bad + 1
          leave
        end
        p = text~pos("." || c, p + 1)
      end
    end
  end
end
if bad > 0 then exit 1
say "PASS check_boundaries (" || checked "files)"
exit 0
strippedOf: procedure
  use arg lines
  out = .MutableBuffer~new
  inside = 0
  do l over lines
    do forever
      if inside then do
        p = l~pos("*/")
        if p = 0 then leave
        l = l~substr(p + 2)
        inside = 0
      end
      p = l~pos("/*")
      if p = 0 then do
        out~append(l, "0a"x)
        leave
      end
      out~append(l~left(p - 1))
      l = l~substr(p + 2)
      inside = 1
    end
  end
  return out~string
failed:
  say "FAIL" arg(1)
  exit 1
