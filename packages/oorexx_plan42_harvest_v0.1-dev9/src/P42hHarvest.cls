/* P42hHarvest.cls -- plan42 harvest: from pinned targets to training records
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat.
 *
 * Per pinned target: check out the pinned commit (sparse), gate every file,
 * run the language front end to get a Plan42 tree, cut fragments, canonicalise
 * and generalise each, and cluster by generalised form.  Then anti-unify
 * clusters of equal skeleton, keep patterns with enough support, and write:
 *
 *   samples.jsonl     plan42 - language - sample       (real source, pinned)
 *   normalised.jsonl  plan42 - language - normalised   (Plan42 generator)
 *   patterns.jsonl    one envelope per pattern (holes, support, provenance)
 *   edges.jsonl       contains / precedes counts between patterns, for SLAM
 *   report.json       coverage: files, gates, front-end failures, gaps
 */

::class P42hFrontEnd public

::method module_version class
  return "0.1-dev9"
::method module_lastChanged class
  return "2026-12-24"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

/* Python is read by Python's own grammar: the estate's existing
 * py2plan42.py (parse only, never imports or runs the input).  C is read by
 * libclang through the Plan42 package's c2plan42.py (dev2; parse only, never
 * compiled).  No Python is written in this package. */
::method init
  expose frameworkDir tmpDir frontPython
  use strict arg frameworkDir, tmpDir, frontPython = "python3"

::method extensions public
  use strict arg language
  if language = "python3" then return .array~of(".py")
  if language = "oorexx" then return .array~of(".rex", ".cls")
  if language = "c" then return .array~of(".c")      /* dev2: headers hold declarations, not bodies */
  return .array~new

::method supports public
  use strict arg language
  return self~extensions(language)~items > 0

::method plan42For public
  expose frameworkDir tmpDir frontPython
  use strict arg path, language, extra = ""
  out = tmpDir || "/frontend.json"
  .P42hShell~run("rm -f" .P42hShell~q(out))
  select
    /* dev7: frontPython= reads Python with another interpreter's grammar
       (3.15's lazy import, in the CPython targets); C stays on python3,
       where libclang is */
    when language = "python3" then cmd = frontPython "-I" .P42hShell~q(frameworkDir || "/tools/py2plan42.py") .P42hShell~q(path) "--compact -o" .P42hShell~q(out)
    when language = "c" then cmd = "python3 -I" .P42hShell~q(frameworkDir || "/tools/c2plan42.py") .P42hShell~q(path) extra self~cIncludes(path) "--compact -o" .P42hShell~q(out)
    otherwise cmd = "rexx" .P42hShell~q(frameworkDir || "/tools/rexx2plan42.rex") .P42hShell~q(path) "--out" .P42hShell~q(out)
  end
  r = .P42hShell~run(cmd)
  answer = .directory~new
  answer["rc"] = r["rc"]
  answer["spec"] = .nil
  answer["error"] = ""
  if r["rc"] \= 0 then do
    if r["err"]~items > 0 then answer["error"] = r["err"][r["err"]~items]
    return answer
  end
  text = .P42hShell~readText(out)
  if text == .nil then do
    answer["error"] = "front end wrote no output"
    return answer
  end
  read = self~readSpec(text)
  answer["spec"] = read["spec"]
  answer["error"] = read["error"]
  return answer

/* dev9: a front end's JSON that the harvest cannot read is that file's
 * front-end failure, not the end of the run (24 Dec 2026: c2plan42 0.11
 * before its release wrote Infinity for musl's 0x1p10000L, and the harvest
 * stopped with SYNTAX in P42hJson on file 125 of 703) */
::method readSpec public
  use strict arg text
  answer = .directory~new
  answer["spec"] = .nil
  answer["error"] = ""
  signal on syntax name unreadable
  answer["spec"] = .P42hJson~parse(text)
  return answer
unreadable:
  c = condition("O")
  answer["spec"] = .nil
  answer["error"] = "front end wrote JSON the harvest cannot read"
  if c \== .nil then if c["MESSAGE"] \== .nil then answer["error"] = answer["error"]":" c["MESSAGE"]
  return answer


/* dev2: include directories for a C file -- its own directory, and the
 * checkout root with its include/ and src/ (the harvest checks each target
 * out under a directory named src_<id>) */
::method cIncludes private
  use strict arg path
  dirs = .array~new
  here = filespec("location", path)
  if here \== "" then dirs~append(here~strip("T", "/"))
  at = path~pos("/src_")
  if at > 0 then do
    rest = path~substr(at + 1)
    slash = rest~pos("/")
    if slash > 0 then do
      root = path~left(at) || rest~left(slash - 1)
      dirs~append(root)
      dirs~append(root || "/include")
      dirs~append(root || "/src")
    end
  end
  text = ""
  do d over dirs
    text = text "-I" .P42hShell~q(d)
  end
  return text~strip

::class P42hHarvest public

::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
  return "2026-12-23"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::method init
  expose verified logging hasher options frontEnd targets licence clusters report units rawReasons
  use strict arg verified, logging, hasher, options
  rawReasons = .directory~new
  frontEnd = .P42hFrontEnd~new(options["framework"], options["work"], options["frontPython"])
  targets = .P42hTargets~new(verified, logging, hasher, options["work"])
  licence = .P42hLicence~new(verified["licence_policy"])
  clusters = .table~new
  units = .array~new
  report = .directory~new
  do k over .array~of("targets", "files_seen", "files_gated_out", "files_excluded_path", "frontend_ok", "frontend_failed", "units", "fragments", "fragments_raw", "fragments_small", "fragments_large", "clusters", "merged_by_lgg", "patterns_cross_project", "patterns_single_project")
    report[k] = 0
  end
  report["skipped_targets"] = .array~new
  report["c_support_targets"] = .array~new
  report["files_with_parse_errors"] = 0
  report["samples_not_utf8"] = 0
  report["parse_errors"] = 0
  report["gated_files"] = .array~new
  report["frontend_failures"] = .array~new
  do m over .array~of("RUN", "TARGET", "MERGE", "EMIT")
    logging~watch("P42hHarvest", m)
  end

::method run public
  expose verified logging options report
  log = logging~for(self, "RUN")
  todo = .array~new
  do v over verified["targets"]
    if \self~wanted(v) then iterate
    todo~append(v)
  end
  log~log(.Log~INFO, "harvest" todo~items "targets; languages" options["languages"]~makeString("L", ",") "; min projects" options["minProjects"])
  n = 0
  do v over todo
    n = n + 1
    log~log(.Log~INFO, "[" || n || "/" || todo~items || "]" v["id"] v["tag"] v["commit"]~left(12))
    self~target(v)
  end
  self~merge
  return self~emit

::method wanted private
  expose options frontEnd report
  use strict arg v
  if v["status"]~left(6) \= "PINNED" then return .false
  if options["only"] \= "" then do
    if wordpos(v["id"], options["only"]) = 0 then return .false
  end
  lang = v["language"]
  hit = .false
  do l over options["languages"]
    if l = lang then hit = .true
  end
  if \hit then return .false
  if \frontEnd~supports(lang) then do
    report["skipped_targets"]~append(v["id"] ": no front end for" lang)
    return .false
  end
  if options["maxTier"] \= "" then do
    if v["tier"] > options["maxTier"] then return .false
  end
  return .true

::method target private
  expose logging options frontEnd targets licence report
  use strict arg v
  log = logging~for(self, "TARGET")
  report["targets"] = report["targets"] + 1
  dir = options["work"] || "/src_" || v["id"]
  /* dev4: what the parser needs to read this C target (P42hCSupport) */
  support = options["cSupport"]
  more = .array~new
  feArgs = ""
  if v["language"] = "c" then more = support~checkoutPaths(v["id"])
  if \targets~checkout(v, dir, more) then do
    log~log(.Log~WARN, "    checkout did not reproduce pinned commit" v["commit"] "- target skipped")
    report["skipped_targets"]~append(v["id"] ": checkout mismatch")
    return
  end
  if v["language"] = "c" then do
    do note over support~prepare(v["id"], dir)
      log~log(.Log~INFO, "    c support:" note)
    end
    feArgs = support~frontEndArgs(v["id"], dir)
    if support~forTarget(v["id"])["listed"] then report["c_support_targets"]~append(v["id"])
  end
  files = self~sourceFiles(dir, v)
  log~log(.Log~INFO, "    files in scope:" files~items)
  blobs = self~blobIds(dir)
  done = 0
  do rel over files
    report["files_seen"] = report["files_seen"] + 1
    if self~excludedPath(rel) then do
      report["files_excluded_path"] = report["files_excluded_path"] + 1
      iterate
    end
    path = dir || "/" || rel
    head = self~headText(path)
    g = licence~fileGate(head)
    if g["class"] \= "INHERIT" then do
      if g["class"] \= "STRUCTURAL" then do
        report["files_gated_out"] = report["files_gated_out"] + 1
        report["gated_files"]~append(v["id"] || ":" || rel || " " || g["class"] || " " || g["reason"])
        iterate
      end
    end
    fe = frontEnd~plan42For(path, v["language"], feArgs)
    if fe["spec"] == .nil then do
      report["frontend_failed"] = report["frontend_failed"] + 1
      report["frontend_failures"]~append(v["id"] || ":" || rel || " rc=" || fe["rc"] || " " || fe["error"]~left(100))
      iterate
    end
    report["frontend_ok"] = report["frontend_ok"] + 1
    /* dev4: files the parser could not read cleanly (C; Plan42 0.1-dev21
       keeps raw what an error touches) */
    src = fe["spec"]["source"]
    if src \== .nil then do
      if src~hasIndex("parse_errors") then do
        if src["parse_errors"] > 0 then do
          report["files_with_parse_errors"] = report["files_with_parse_errors"] + 1
          report["parse_errors"] = report["parse_errors"] + src["parse_errors"]
        end
      end
    end
    self~countRaw(fe["spec"])
    origin = .directory~new
    origin["target"] = v["id"]
    origin["family"] = v["family"]
    origin["language"] = v["language"]
    origin["repo"] = v["repo"]
    origin["tag"] = v["tag"]
    origin["commit"] = v["commit"]
    origin["licence"] = v["licence_ids"]
    origin["path"] = rel
    origin["blob"] = blobs[rel]
    origin["local"] = path
    origin["role"] = "code"
    low = rel~lower
    if low~pos("test") > 0 then origin["role"] = "test"
    self~harvestSpec(fe["spec"], origin)
    done = done + 1
    if done // 25 = 0 then log~log(.Log~INFO, "    parsed" done "of" files~items "files; clusters so far" self~clusterCount)
  end
  log~log(.Log~INFO, "    done:" done "files parsed; clusters" self~clusterCount)

/* why the front end fell back to raw source: the coverage gap, by reason */
::method countRaw private
  expose rawReasons
  use strict arg spec
  if spec["nodes"] == .nil then return
  do n over spec["nodes"]
    if \n~isA(.MapCollection) then iterate
    if n["op"] \== "impl" then iterate
    nm = n["name"]
    if nm == .nil then iterate
    if nm~string~pos("raw") = 0 then iterate
    why = "unspecified"
    if n["abstract"] \== .nil then why = n["abstract"]~string
    if \rawReasons~hasIndex(why) then rawReasons[why] = 0
    rawReasons[why] = rawReasons[why] + 1
  end
  return

::method rawReasonList public
  expose rawReasons
  out = .array~new
  do why over rawReasons~allIndexes
    out~append(rawReasons[why]~right(8, "0") || " " || why)
  end
  out = out~sort
  top = .array~new
  do i = out~items to 1 by -1
    parse value out[i] with count why
    d = .directory~new
    n = count~strip("L", "0")
    if n == "" then n = "0"
    d["count"] = n
    d["reason"] = .P42hJson~str(why)
    top~append(d)
    if top~items >= 25 then leave
  end
  return top

::method clusterCount private
  expose clusters
  return clusters~items

::method sourceFiles private
  use strict arg dir, v
  exts = .P42hFrontEnd~new("", "")~extensions(v["language"])
  r = .P42hShell~run("cd" .P42hShell~q(dir) "&& git ls-files")
  files = .array~new
  /* git ls-files lists the whole index; only files inside the declared
   * scope and present in the sparse working tree are harvested */
  do rel over r["out"]
    ok = .false
    do e over exts
      if rel~right(e~length) == e then ok = .true
    end
    if \ok then iterate
    inScope = .false
    do sp over v["scope"]
      sp = sp~string
      if rel == sp then inScope = .true
      if rel~left(sp~length + 1) == sp || "/" then inScope = .true
    end
    if \inScope then iterate
    if .Stream~new(dir || "/" || rel)~query("exists") = "" then iterate
    files~append(rel)
  end
  return files

/* git blob id of every tracked file: provenance that ties each sample to
 * the pinned commit without re-hashing whole files */
::method blobIds private
  use strict arg dir
  r = .P42hShell~run("git -C" .P42hShell~q(dir) "ls-files -s")
  ids = .directory~new
  do line over r["out"]
    parse var line mode blob stage "09"x rel
    ids[rel] = blob
  end
  return ids

::method excludedPath private
  use strict arg rel
  low = "/" || rel~lower
  do w over .array~of("/vendor/", "/third_party/", "/thirdparty/", "/extern/", "/external/", "/_vendor/", "/deps/", "/site-packages/")
    if low~pos(w) > 0 then return .true
  end
  return .false

::method headText private
  use strict arg path
  s = .Stream~new(path)
  s~open("READ")
  buf = .MutableBuffer~new
  do i = 1 to 60
    if s~lines = 0 then leave
    buf~append(s~linein, "0a"x)
  end
  s~close
  return buf~string

::method harvestSpec private
  expose options clusters report units
  use strict arg spec, origin
  do u over .P42hFragmenter~routines(spec)
    report["units"] = report["units"] + 1
    unitKeys = .array~new
    do f over .P42hFragmenter~fragments(u)
      report["fragments"] = report["fragments"] + 1
      raw = f["raw"]
      canon = .P42hCanon~stmts(raw)
      if canon~items = 0 then iterate
      if .P42hCanon~hasRaw(canon) then do
        report["fragments_raw"] = report["fragments_raw"] + 1
        iterate
      end
      size = .P42hCanon~size(canon)
      if size < options["minSize"] then do
        report["fragments_small"] = report["fragments_small"] + 1
        iterate
      end
      if size > options["maxSize"] then do
        report["fragments_large"] = report["fragments_large"] + 1
        iterate
      end
      sig = .nil
      if f["kind"] = "routine" then sig = f["params"]
      ab = .P42hAbstractor~new(sig)
      general = ab~stmts(canon)
      key = .P42hJson~encode(general)
      c = clusters[key]
      if c == .nil then do
        c = .directory~new
        c["key"] = key
        c["plan42"] = general
        c["kind"] = f["kind"]
        c["size"] = size
        c["holes"] = ab~holes
        c["params"] = ab~params
        c["instances"] = .array~new
        c["projects"] = .set~new
        c["families"] = .set~new
        c["languages"] = .set~new
        c["intents"] = .array~new
        c["roles"] = .set~new
        c["lggHoles"] = .array~new
        clusters[key] = c
        report["clusters"] = report["clusters"] + 1
      end
      inst = .directory~new
      inst["origin"] = origin
      inst["span"] = .P42hFragmenter~span(raw)
      inst["bindings"] = ab~bindings
      inst["unit"] = u["name"]
      inst["class"] = u["class"]
      inst["concrete"] = .P42hJsonText~new(canon)                /* dev3: held as text, see P42hJsonText */
      c["instances"]~append(inst)
      c["projects"]~put(origin["target"])
      c["families"]~put(origin["family"])
      c["languages"]~put(origin["language"])
      c["roles"]~put(origin["role"])
      if f["kind"] = "routine" then do
        if u["intent"] \= "" then do
          if c["intents"]~items < 5 then c["intents"]~append(u["intent"]~left(240))
        end
      end
      unitKeys~append(.array~of(key, inst["span"]["first"], inst["span"]["last"], f["kind"]))
    end
    units~append(unitKeys)
  end
  return

/* Anti-unification: clusters with the same skeleton (structure with every
 * hole name and literal erased) are merged when their least general
 * generalisation needs at most options["lggHoles"] new expression holes. */
::method merge private
  expose clusters logging options report
  log = logging~for(self, "MERGE")
  groups = .table~new
  do key over clusters~allIndexes
    c = clusters[key]
    sk = .P42hJson~encode(self~skeleton(c["plan42"]))
    g = groups[sk]
    if g == .nil then do
      g = .array~new
      groups[sk] = g
    end
    g~append(c)
  end
  merged = 0
  examined = 0
  do sk over groups~allIndexes
    g = groups[sk]
    if g~items < 2 then iterate
    examined = examined + 1
    /* biggest support first; compare at most 40 per skeleton */
    order = self~bySupport(g)
    base = order[1]
    do i = 2 to order~items
      if i > 40 then leave
      other = order[i]
      u = .P42hUnify~new(options["lggHoles"], self~highestHole(base["lggHoles"]))
      m = u~lgg(base["plan42"], other["plan42"])
      if m == .nil then iterate
      if u~holes~items = 0 then iterate
      /* fold other into base under the generalised form */
      base["plan42"] = m
      do h over u~holes
        base["lggHoles"]~append(h)
      end
      do inst over other["instances"]
        base["instances"]~append(inst)
      end
      do p over other["projects"]
        base["projects"]~put(p)
      end
      do p over other["families"]
        base["families"]~put(p)
      end
      do p over other["roles"]
        base["roles"]~put(p)
      end
      do p over other["intents"]
        if base["intents"]~items < 5 then base["intents"]~append(p)
      end
      clusters~remove(other["key"])
      merged = merged + 1
    end
  end
  report["merged_by_lgg"] = merged
  log~log(.Log~INFO, "anti-unification: skeleton groups examined" examined "; clusters merged" merged "; clusters now" clusters~items)
  return

::method highestHole private
  use strict arg names
  top = 0
  do h over names
    n = h~substr(2)
    if datatype(n, "W") then do
      if n > top then top = n
    end
  end
  return top

/* holes from anti-unification still present in the pattern, once each */
::method liveLggHoles private
  use strict arg c
  text = .P42hJson~encode(c["plan42"])
  live = .array~new
  seen = .set~new
  do h over c["lggHoles"]
    if seen~hasIndex(h) then iterate
    seen~put(h)
    if text~pos('"' || h || '"') > 0 then live~append(h)
  end
  return live

::method bySupport private
  use strict arg g
  /* descending instance count; ties keep their order.  Keyed sort: the
     support count padded to 8 digits, then the position, so it is O(n log n) */
  items = .array~new
  do c over g
    items~append(c)
  end
  keys = .array~new
  do i = 1 to items~items
    keys~append((99999999 - items[i]["instances"]~items)~right(8, "0") || i~right(8, "0"))
  end
  keys = keys~sort
  out = .array~new
  do k over keys
    out~append(items[k~substr(9)])
  end
  return out

::method skeleton private
  use strict arg x
  if x == .nil then return .nil
  if x~isA(.Array) then do
    out = .array~new
    do item over x
      out~append(self~skeleton(item))
    end
    return out
  end
  if x~isA(.MapCollection) then do
    /* leaves erased whole: a literal and a variable must meet in one group
     * so that anti-unification can decide between them */
    if wordpos(x["op"], "var literal nil") > 0 then return "_"
    out = .directory~new
    do key over x~allIndexes
      v = x[key]
      if key = "value" then do
        if x["op"] == "literal" then do
          out[key] = "_"
          iterate
        end
      end
      if wordpos(key, "name routine var") > 0 then do
        if v~isA(.String) then do
          if self~isHole(v) then do
            out[key] = "_"
            iterate
          end
        end
      end
      if v == .nil then out[key] = .nil
      else do
        if v~isA(.Array) | v~isA(.MapCollection) then out[key] = self~skeleton(v)
        else out[key] = v
      end
    end
    return out
  end
  return x

::method isHole private
  use strict arg s
  t = s~string
  if t~left(5) = "self." then t = t~substr(6)
  if t~length < 2 then return .false
  if "pvelfamh"~pos(t~left(1)) = 0 then return .false
  return datatype(t~substr(2), "W")

::method emit private
  expose clusters logging options hasher report units verified
  log = logging~for(self, "EMIT")
  outDir = options["out"]
  .P42hShell~run("mkdir -p" .P42hShell~q(outDir))
  pf = self~openOut(outDir || "/patterns.jsonl")
  sf = self~openOut(outDir || "/samples.jsonl")
  nf = self~openOut(outDir || "/normalised.jsonl")
  ef = self~openOut(outDir || "/edges.jsonl")
  kept = .table~new
  keys = clusters~allIndexes
  log~log(.Log~INFO, "selecting patterns from" keys~items "clusters")
  do key over keys
    c = clusters[key]
    support = c["instances"]~items
    projects = c["projects"]~items
    grade = ""
    if projects >= options["minProjects"] then grade = "cross-project"
    else do
      if support >= options["minSupport"] then grade = "single-project"
    end
    if grade = "" then iterate
    c["grade"] = grade
    kept[key] = c
    if grade = "cross-project" then report["patterns_cross_project"] = report["patterns_cross_project"] + 1
    else report["patterns_single_project"] = report["patterns_single_project"] + 1
  end
  log~log(.Log~INFO, "patterns kept:" kept~items "(cross-project" report["patterns_cross_project"] || ", single-project" report["patterns_single_project"] || ")")
  /* most-supported first; maxEmit (0 = all) bounds emission time, never
     the counts above */
  order = self~bySupport(kept~allItems)
  limit = options["maxEmit"]
  if limit = "" then limit = 0
  if limit > 0 then log~log(.Log~INFO, "emitting the" limit "most-supported of" order~items "patterns (maxEmit)")
  report["patterns_emitted"] = 0
  n = 0
  probed = .false
  do c over order
    if limit > 0 then do
      if n >= limit then leave
    end
    n = n + 1
    report["patterns_emitted"] = n
    c["id"] = "p42h-" || hasher~short(.P42hJson~encode(c["plan42"]), 16)
    routine = self~patternRoutine(c)
    if \probed then do
      report["backend_probe"] = self~probeBackends(c, routine)
      probed = .true
    end
    pf~lineout(.P42hJson~encode(self~envelope(c, routine)))
    self~emitSamples(c, routine, sf)
    self~emitNormalised(c, routine, nf)
    if n // 50 = 0 then log~log(.Log~INFO, "    emitted" n "of" kept~items "patterns")
  end
  /* edges only between emitted patterns (an unemitted pattern has no id) */
  emitted = .table~new
  do key over kept~allIndexes
    if kept[key]~hasIndex("id") then emitted[key] = kept[key]
  end
  edges = self~edges(emitted)
  do e over edges
    ef~lineout(.P42hJson~encode(e))
  end
  pf~close
  sf~close
  nf~close
  ef~close
  report["patterns"] = kept~items
  report["edges"] = edges~items
  report["frontend_fallback_reasons"] = self~rawReasonList
  return report

::method openOut private
  use strict arg path
  .P42hShell~run("rm -f" .P42hShell~q(path))
  s = .Stream~new(path)
  s~open("WRITE REPLACE")
  return s

/* The pattern is itself a valid Plan42 routine: every hole supplied from
 * outside the fragment (p, e, l, f, h) is lifted to a parameter, so the
 * existing Plan42 backends can render it in each target language. */
::method patternRoutine private
  use strict arg c
  params = .array~new
  /* only holes still present after anti-unification become parameters */
  text = .P42hJson~encode(c["plan42"])
  if text~pos('"self') > 0 then params~append("self")
  do p over c["params"]
    if p = "self" then iterate
    if text~pos('"' || p || '"') > 0 then params~append(p)
  end
  do h over self~liveLggHoles(c)
    params~append(h)
  end
  r = .directory~new
  r["op"] = "routine"
  r["name"] = c["id"]~changeStr("-", "_")
  r["params"] = params
  r["body"] = c["plan42"]
  return r

::method mentions private
  use strict arg x, name
  return .P42hJson~encode(x)~pos('"' || name) > 0

::method envelope private
  expose options
  use strict arg c, routine
  e = .directory~new
  e["schema"] = "plan42.harvest.pattern/1"
  e["framework"] = options["frameworkName"]              /* dev4 */
  e["pattern_id"] = c["id"]
  e["grade"] = c["grade"]
  e["kind"] = c["kind"]
  e["size_nodes"] = c["size"]
  e["support"] = c["instances"]~items
  e["projects"] = self~sortedArray(c["projects"])
  e["families"] = self~sortedArray(c["families"])
  e["languages"] = self~sortedArray(c["languages"])
  e["roles"] = self~sortedArray(c["roles"])
  e["holes"] = c["holes"]
  e["lgg_holes"] = self~liveLggHoles(c)
  e["intents"] = c["intents"]
  e["plan42"] = routine
  occ = .array~new
  do inst over c["instances"]
    o = inst["origin"]
    d = .directory~new
    d["target"] = o["target"]
    d["commit"] = o["commit"]
    d["path"] = o["path"]
    d["lines"] = .P42hJson~str(inst["span"]["first"] || "-" || inst["span"]["last"])
    d["unit"] = inst["unit"]
    occ~append(d)
    if occ~items >= 50 then leave
  end
  e["occurrences"] = occ
  return e

::method sortedArray private
  use strict arg s
  return s~allItems~sort

/* plan42 - language - sample: real source text at the pinned commit, with
 * the bindings that instantiate the pattern's holes for this sample */
::method emitSamples private
  expose options hasher report
  use strict arg c, routine, out
  chosen = .array~new
  seenProjects = .set~new
  do inst over c["instances"]
    p = inst["origin"]["target"]
    if seenProjects~hasIndex(p) then iterate
    seenProjects~put(p)
    chosen~append(inst)
    if chosen~items >= options["maxSamples"] then leave
  end
  if chosen~items < options["maxSamples"] then do inst over c["instances"]
    if chosen~hasItem(inst) then iterate
    chosen~append(inst)
    if chosen~items >= options["maxSamples"] then leave
  end
  do inst over chosen
    o = inst["origin"]
    text = self~sourceSlice(o["local"], inst["span"])
    if text == "" then iterate
    if \.P42hJson~isUtf8(text) then do                  /* dev5: a JSONL line must be UTF-8 */
      report["samples_not_utf8"] = report["samples_not_utf8"] + 1
      iterate
    end
    r = .directory~new
    r["schema"] = "plan42.harvest.sample/1"
    r["framework"] = options["frameworkName"]            /* dev4: the Plan42 release that made this record */
    r["pattern_id"] = c["id"]
    r["plan42"] = routine
    r["language"] = o["language"]
    s = .directory~new
    s["text"] = .P42hJson~str(text)
    s["text_sha256"] = hasher~sha256(text)
    s["repo"] = o["repo"]
    s["tag"] = .P42hJson~str(o["tag"])
    s["commit"] = o["commit"]
    s["path"] = o["path"]
    s["git_blob"] = o["blob"]
    s["lines"] = .P42hJson~str(inst["span"]["first"] || "-" || inst["span"]["last"])
    s["licence"] = o["licence"]
    s["role"] = o["role"]
    s["unit"] = inst["unit"]
    r["sample"] = s
    b = .directory~new
    do h over inst["bindings"]~allIndexes
      b[h] = .P42hJson~str(inst["bindings"][h]~string)
    end
    r["bindings"] = b
    r["concrete_plan42"] = inst["concrete"]
    out~lineout(.P42hJson~encode(r))
  end
  return

::method sourceSlice private
  use strict arg path, span
  if span["first"] = 0 then return ""
  lines = .P42hShell~readLines(path)
  if lines == .nil then return ""
  buf = .MutableBuffer~new
  last = span["last"]
  if last > lines~items then last = lines~items
  do i = span["first"] to last
    buf~append(lines[i])
    if i < last then buf~append("0a"x)
  end
  return buf~string

/* plan42 - language - normalised: the pattern rendered by the estate's own
 * Plan42 generator (run_plan42.rex --dry-run) for each target language */
::method emitNormalised private
  expose options
  use strict arg c, routine, out
  spec = .directory~new
  spec["spec"] = "1.1"
  spec["module"] = "P42hPattern" || c["id"]~substr(6)~left(8)
  spec["nodes"] = .array~of(routine)
  specPath = options["work"] || "/pattern.plan42.json"
  .P42hShell~writeText(specPath, .P42hJson~encode(spec))
  do lang over options["normaliseTo"]
    genPath = options["work"] || "/pattern.gen"
    .P42hShell~run("rm -f" .P42hShell~q(genPath))
    cmd = "cd" .P42hShell~q(options["framework"]) "&& REXX_PATH=" || .P42hShell~q(options["framework"]) || ":$REXX_PATH rexx run_plan42.rex" .P42hShell~q(specPath) "--target" lang "--dry-run --quiet --output" .P42hShell~q(genPath)
    g = .P42hShell~run(cmd)
    text = .P42hShell~readText(genPath)
    r = .directory~new
    r["schema"] = "plan42.harvest.normalised/1"
    r["framework"] = options["frameworkName"]            /* dev4: the Plan42 release that made this record */
    r["pattern_id"] = c["id"]
    r["plan42"] = routine
    r["language"] = lang~lower
    gen = .directory~new
    gen["tool"] = "plan42 run_plan42.rex --dry-run"
    gen["rc"] = g["rc"]
    r["generator"] = gen
    if text == .nil then do
      r["status"] = "not-generated"
      r["normalised"] = .nil
      msg = ""
      if g["out"]~items > 0 then msg = g["out"][g["out"]~items]
      if g["err"]~items > 0 then msg = g["err"][g["err"]~items]
      r["generator_message"] = .P42hJson~str(msg~left(200))
    end
    else do
      body = self~routineText(text, routine["name"], lang)
      status = "generated"
      if body~pos("_p42_unresolved") > 0 then status = "generated-with-unresolved"
      if text~pos("not implemented in this generator") > 0 then status = "backend-gap"
      r["status"] = status
      r["normalised"] = .P42hJson~str(body)
      r["normalised_sha256"] = .P42hJson~str(self~hashText(body))
    end
    out~lineout(.P42hJson~encode(r))
  end
  return

/* One pattern through every backend named in options["probe"]: records which
 * backends can render a routine at all, without repeating a known gap for
 * every pattern.  Only options["normaliseTo"] languages get lower records. */
::method probeBackends private
  expose options
  use strict arg c, routine
  answer = .array~new
  saved = options["normaliseTo"]
  sink = .MutableBuffer~new
  do lang over options["probe"]
    options["normaliseTo"] = .array~of(lang)
    tmp = options["work"] || "/probe.jsonl"
    s = self~openOut(tmp)
    self~emitNormalised(c, routine, s)
    s~close
    rec = .P42hJson~parse(.P42hShell~readText(tmp))
    d = .directory~new
    d["language"] = lang~lower
    d["status"] = rec["status"]
    d["pattern_id"] = c["id"]
    answer~append(d)
  end
  options["normaliseTo"] = saved
  return answer

::method hashText private
  expose hasher
  use strict arg text
  return hasher~sha256(text)

/* The generator writes a whole program (helper preamble, entry point).  The
 * normalised form is the pattern routine alone: from its definition line to
 * the next top-level line.  Languages without a known definition shape keep
 * the whole output. */
::method routineText private
  use strict arg text, name, lang
  if lang \= "PYTHON3" then return text
  lines = text~makeArray("0a"x)
  start = 0
  do i = 1 to lines~items
    if lines[i]~left(5 + name~length) == "def" name || "(" then do
      start = i
      leave
    end
  end
  if start = 0 then return text
  buf = .MutableBuffer~new(lines[start])
  do i = start + 1 to lines~items
    l = lines[i]
    if l \= "" then do
      c = l~left(1)
      if c \= " " then do
        if c \= "09"x then leave
      end
    end
    buf~append("0a"x, l)
  end
  return buf~string~strip("T")

/* contains: a routine pattern and a smaller pattern harvested from inside
 * the same unit; precedes: two non-overlapping kept fragments of one unit
 * in source order (approximate: by source line).  Counts become SLAM edge
 * priors; tested scores come later from qualification runs. */
::method edges private
  expose units
  use strict arg kept
  counts = .table~new
  do unitKeys over units
    hits = .array~new
    whole = .nil
    do k over unitKeys
      c = kept[k[1]]
      if c == .nil then iterate
      if k[4] = "routine" then whole = c["id"]
      else hits~append(.array~of(c["id"], k[2], k[3]))
    end
    if whole \== .nil then do h over hits
      self~count(counts, whole, h[1], "contains")
    end
    n = hits~items
    do i = 1 to n
      do j = 1 to n
        if i = j then iterate
        if hits[j][2] = hits[i][3] + 1 then self~count(counts, hits[i][1], hits[j][1], "precedes")
      end
    end
  end
  edges = .array~new
  do key over counts~allIndexes
    edges~append(counts[key])
  end
  return edges

::method count private
  use strict arg counts, a, b, kind
  key = kind || "|" || a || "|" || b
  e = counts[key]
  if e == .nil then do
    e = .directory~new
    e["schema"] = "plan42.harvest.edge/1"
    e["kind"] = kind
    e["from"] = a
    e["to"] = b
    e["count"] = 0
    counts[key] = e
  end
  e["count"] = e["count"] + 1
  return

::requires "P42hSupport.cls"
::requires "P42hCSupport.cls"
::requires "P42hLicence.cls"
::requires "P42hTargets.cls"
::requires "P42hTree.cls"
::requires "LoggingCore.cls"
