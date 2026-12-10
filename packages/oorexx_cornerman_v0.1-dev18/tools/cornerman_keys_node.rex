#!/usr/bin/env rexx
/* cornerman_keys_node.rex -- what certificates and private keys this machine
 * already has, and whether its Cornerman mail kit is right. Reads only.
 *
 *  Architecture: Tom Dyer (9 Dec 2026 12:04: we need to get the ssl keys;
 *                they are on london1).
 *  Code:         Claude (Opus 5.5), 2026-12-09, on CornermanKeys.cls (dev15,
 *                KY01-KY16, REQ-00008899).
 *
 *  rexx cornerman_keys_node.rex scan [DIR...] [--name HOST]... [--secrets DIR] [--logs DIR]
 *  rexx cornerman_keys_node.rex check [--secrets DIR] [--logs DIR] [--mailca FILE] [--selector NAME]
 *
 *  Run it from the package's tools/ directory in an alchemy checkout. It
 *  needs three packages only: this one, oorexx_logging_v0.7 and
 *  oorexx_slam_sleeperhold_v0.3. It finds the interpreter running it, sets
 *  REXX_PATH to those three and runs itself again.
 *
 *  scan lists every certificate and private key under the directories (the
 *  usual places when none are given): names, purposes, expiry, which key
 *  pairs with which certificate (by a hash of the public key), and which fit
 *  Cornerman's roles. It never prints a key. Where a file fits, it prints
 *  the install commands for you to run; it runs none of them.
 *  check checks <secrets>/mail.key, mail.crt, dkim.key and the mail CA the
 *  way the service will, and prints the DKIM DNS record to publish.
 *  Defaults: secrets /etc/cornerman/secrets, logs /var/log/cornerman.
 *  Exit 0 done (scan) or OK (check); 1 stopped or refused; 2 usage.
 */
parse arg action rest
parse source . . me
action = action~lower
if action \== "scan" & action \== "check" then exit usage()
secrets = "/etc/cornerman/secrets"
logs = "/var/log/cornerman"
mailCa = ""
selector = ""
dirs = .array~new
names = .array~new
words = rest~space~makeArray(" ")
i = 1
do while i <= words~items
  w = words[i]
  v = words[i + 1]
  select
    when w = "--secrets" & v \== .nil then secrets = v
    when w = "--logs" & v \== .nil then logs = v
    when w = "--mailca" & v \== .nil & action == "check" then mailCa = v
    when w = "--selector" & v \== .nil & action == "check" then selector = v
    when w = "--name" & v \== .nil & action == "scan" then names~append(v)
    when w~left(2) \== "--" & action == "scan" then do
      dirs~append(w)
      i = i + 1
      iterate
    end
    otherwise exit usage()
  end
  i = i + 2
end
if value("CM_KEYS_KIT", , "ENVIRONMENT") \== "1" then exit launch(me, action rest)
exit runTool(action, secrets, logs, mailCa, selector, dirs, names)

usage: procedure
  say "usage: rexx cornerman_keys_node.rex scan [DIR...] [--name HOST]... [--secrets DIR] [--logs DIR]"
  say "       rexx cornerman_keys_node.rex check [--secrets DIR] [--logs DIR] [--mailca FILE] [--selector NAME]"
  return 2

/* ------------------------------------------------------------------ */
/* pass 1: the kit, then run again inside it                            */
launch: procedure
  use arg me, argLine
  say "cornerman_keys_node: preflight"
  here = filespec("location", me)~strip("T", "/")
  pkg = ""
  if filespec("name", here) = "tools" then do
    up = filespec("location", here)~strip("T", "/")
    if filespec("name", up)~left(25) = "oorexx_cornerman_v0.1-dev" then if .File~new(up"/CornermanKeys.cls")~exists then pkg = up
  end
  if pkg = "" then do
    say "STOP run it from the tools/ directory of an oorexx_cornerman_v0.1-dev15 (or later) package in an alchemy checkout"
    return 1
  end
  root = filespec("location", filespec("location", pkg)~strip("T", "/"))~strip("T", "/")
  kit = .array~of(pkg, root"/packages/oorexx_logging_v0.7/src", root"/packages/oorexx_slam_sleeperhold_v0.3")
  missing = 0
  do d over kit
    if \.File~new(d)~isDirectory then do
      say "STOP missing kit directory" d
      missing = missing + 1
    end
  end
  if missing > 0 then do
    say "Add it to the checkout, for example:"
    say "git -C" root "sparse-checkout add packages/oorexx_logging_v0.7 packages/oorexx_slam_sleeperhold_v0.3"
    return 1
  end
  rexxBin = findRexx()
  if rexxBin = "" then do
    say "STOP cannot find the rexx interpreter; run with its directory on PATH"
    return 1
  end
  say "PASS rexx" rexxBin
  say "PASS kit " kit~makeString("L", " ")
  kit~append(filespec("location", rexxBin)~strip("T", "/"))
  kitPath = kit~makeString("L", ":")
  address system 'env CM_KEYS_KIT=1 REXX_PATH="'kitPath'" "'rexxBin'" "'me'"' argLine
  return rc

findRexx: procedure
  /* the interpreter running this script: the parent of the shell it spawns
     (sudo may drop rexx from PATH) */
  out = .array~new
  address system "readlink /proc/$PPID/exe" with output using (out) error using (.array~new)
  if out~items > 0 then if filespec("name", out[1]~strip) = "rexx" then return out[1]~strip
  out = .array~new
  address system "command -v rexx" with output using (out) error using (.array~new)
  if out~items > 0 then return out[1]~strip
  do c over .array~of("/usr/local/bin/rexx", "/usr/bin/rexx", "/opt/oorexx/bin/rexx")
    if .File~new(c)~exists then return c
  end
  return ""

/* ------------------------------------------------------------------ */
/* pass 2: inside the kit                                               */
runTool: procedure
  use arg action, secrets, logs, mailCa, selector, dirs, names
  signal on syntax name kitBroken
  x = .context~package~loadPackage("CornermanKeys.cls")
  signal off syntax
  tool = .CmKeyTool~new(secrets, logs)
  if action == "scan" then do
    if dirs~items = 0 then dirs = .CmKeyTool~defaultDirs
    x = tool~scan(dirs, names)
  end
  else x = tool~check(mailCa, selector)
  return tool~exitCode
kitBroken:
  c = condition("O")
  say "STOP the kit did not load:" c~message
  return 1
