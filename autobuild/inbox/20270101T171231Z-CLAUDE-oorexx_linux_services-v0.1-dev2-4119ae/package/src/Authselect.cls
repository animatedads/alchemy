/* Authselect.cls -- authselect of Red Hat systems: the files of PAM and nsswitch.conf are made out of a profile.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 * The profiles are the genuine ones (package authselect-libs). What this makes is the same, byte for byte, as what authselect 1.2.7
 * of Rocky Linux 9 made for the 13 choices in tests/real/authselect; its words are those of the real program.
 */
::requires "ShellWorld.cls"
::requires "ShellCommands.cls"

::class Authselect public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant top "/usr/share/authselect/default/"
/* file of the profile -> where it is linked from */
::method files class
  return .array~of("nsswitch.conf /etc/nsswitch.conf", "system-auth /etc/pam.d/system-auth", "password-auth /etc/pam.d/password-auth", "smartcard-auth /etc/pam.d/smartcard-auth", "fingerprint-auth /etc/pam.d/fingerprint-auth", "switchable-auth /etc/pam.d/switchable-auth", "postlogin /etc/pam.d/postlogin", "dconf-db /etc/dconf/db/distro.d/20-authselect", "dconf-locks /etc/dconf/db/distro.d/locks/20-authselect")
/* the order in which the program looks at them */
::method order class; return "system-auth password-auth fingerprint-auth smartcard-auth postlogin nsswitch.conf"
::method textOf class; use strict arg w, path; n = w~node(path); if n == .nil then return .nil; if n["type"] == "d" then return .nil; return n["data"]
::method exists class; use strict arg w, profile; return w~isDir(self~top || profile) & profile \== ""
::method features class       /* every feature that a file of the profile asks for */
  use strict arg w, profile
  out = .array~new
  do f over w~children(self~top || profile)
    rest = self~textOf(w, self~top || profile || "/" || f); if f == "README" then iterate
    do while rest~pos('{') > 0
      parse var rest "{" op " " cond "}" rest
      if wordPos(op, "if include exclude continue stop imply") = 0 then iterate
      do while cond~pos('"') > 0; parse var cond '"' n '"' cond; if n~pos("with") = 1, \out~hasItem(n) then out~append(n); end
    end
  end
  return out~sort

/* {imply "a" if "b"} first; then line by line */
::method implied class
  use strict arg text, on
  do l over text~makeArray("0a"x)
    if l~left(7) == "{imply " then do; parse var l '{imply "' a '" if ' cond "}"; if self~true(cond, on) then on~put(a); end
  end
::method true class
  use strict arg cond, on
  val = .false; op = "or"; no = .false; c = cond~strip
  do while c \== ""
    if c~left(1) == '"' then do
      parse var c '"' n '"' c; v = on~hasIndex(n); if no then v = \v; no = .false
      if op == "or" then val = val | v; else val = val & v
    end
    else do; parse var c w c; if w == "not" then no = .true; else op = w; end
    c = c~strip("L")
  end
  return val
::method render class
  use strict arg text, on
  out = .array~new; nl = "0a"x; self~implied(text, on)
  do l over text~makeArray(nl)
    keep = .true; had = .false
    if l~left(7) == "{imply " then iterate
    if l~left(10) == "{continue " then do; parse var l "{continue if " c "}"; if \self~true(c, on) then leave; iterate; end
    if l~left(6) == "{stop " then do; parse var l "{stop if " c "}"; if self~true(c, on) then leave; iterate; end
    do while l~pos("{") > 0
      parse var l a "{" op b "}" z
      if op == "include" | op == "exclude" then do
        parse var b "if " c; yes = self~true(c, on); if op == "exclude" then yes = \yes
        if \yes then do; keep = .false; leave; end
        l = a || z; had = .true; iterate
      end
      if op \== "if" then leave
      /* "feature":text or "feature":text|otherwise */
      k = self~colon(b); c = b~left(k - 1); v = b~substr(k + 1); parse var v yes "|" other
      if self~true(c, on) then l = a || yes || z; else l = a || other || z
      had = .true
    end
    if \keep then iterate
    /* the program takes the blanks off the end; of a line of blanks one stays */
    if had then do; l = l~strip("T"); if l == "" then l = " "; end
    out~append(l)
  end
  return out
::method colon class          /* the : behind the last " of the condition */
  use strict arg b
  q = .false; do i = 1 to b~length; c = b~subchar(i); if c == '"' then q = \q; if c == ":", \q then return i; end
  return b~length + 1

/* the text of one file, as the program writes it (with its head) or shows it */
::method make class
  use strict arg w, profile, on, file, head = ""
  nl = "0a"x; text = self~textOf(w, self~top || profile || "/" || file); if text == .nil then return .nil
  l = self~tidy(self~render(text, on))
  if file \== "nsswitch.conf" then return head || l
  note = .resources~nsswitch~makeString("L", nl) || nl || nl
  /* the maps that the profile sets are taken out of the administrator's file */
  have = .set~new; do x over l~makeArray(nl); parse var x k ":" .; if x~left(1) \== "#", x~pos(":") > 0 then have~put(k~strip); end
  mine = self~textOf(w, "/etc/authselect/user-nsswitch.conf"); rest = ""
  if mine \== .nil then do x over mine~makeArray(nl)
    parse var x k ":" .; if x~strip("L")~left(1) \== "#", x~pos(":") > 0, have~hasIndex(k~strip) then iterate
    rest = rest || x || nl
  end
  return head || note || l || nl || "# Included from /etc/authselect/user-nsswitch.conf" || nl || nl || rest
::method tidy class
  use strict arg lines
  if lines~items = 0 then return ""
  return lines~makeString("L", "0a"x) || "0a"x
::method maps class
  use strict arg w, profile, on
  out = .array~new; do x over self~render(self~textOf(w, self~top || profile || "/nsswitch.conf"), on); parse var x k ":" .; if x~left(1) \== "#", x~pos(":") > 0 then out~append(k~strip); end
  return out
::method test class
  use strict arg w, profile, on
  nl = "0a"x; out = ""
  do f over self~files
    parse var f name place; t = self~make(w, profile, on, name); if t == .nil then iterate
    if out \== "" then out = out || nl || nl
    out = out || "File" place || ":" || nl || t
  end
  return out

/* what is chosen: Array of (profile, Set of features), or .nil */
::method current class
  use strict arg w
  t = self~textOf(w, "/etc/authselect/authselect.conf"); if t == .nil then return .nil
  l = t~makeArray("0a"x); on = .set~new; do i = 2 to l~items; if l[i] \== "" then on~put(l[i]); end
  return .array~of(l[1], on)
/* write everything; the state folder keeps a copy to compare with */
::method writeAll class
  use strict arg w, profile, on
  nl = "0a"x; stamp = date("W")~left(3) date("M")~left(3) word(date("N"), 1)~right(2) time("N") date("S")~left(4)
  head = "# Generated by authselect on" stamp || nl || "# Do not modify this file manually." || nl || nl
  w~mkdir("/etc/authselect"); w~mkdir("/var/lib/authselect")
  do f over self~files
    parse var f name place; t = self~make(w, profile, on, name, head); if t == .nil then iterate
    do p over .array~of("/etc/authselect/" || name, "/var/lib/authselect/" || name); self~own(w, w~file(p, t)); end
    if name~left(5) == "dconf" then iterate
    if w~present(place) then w~remove(place)
    w~link(place, "/etc/authselect/" || name); n = w~lnode(place); n["owner"] = "root"; n["group"] = "root"
  end
  conf = profile || nl; do x over on~makeArray~sort; conf = conf || x || nl; end
  self~own(w, w~file("/etc/authselect/authselect.conf", conf))
::method own class; use strict arg w, n; n["owner"] = "root"; n["group"] = "root"; n["mode"] = "0644"
/* the lines of complaint about what is not as authselect left it */
::method changed class
  use strict arg w
  out = .array~new; now = self~current(w)
  do name over self~order~makeArray(" ")
    place = "/etc/pam.d/" || name; if name == "nsswitch.conf" then place = "/etc/nsswitch.conf"
    if now == .nil then do; if w~present(place) then out~append("File [" || place || "] exists but it needs to be overwritten!"); iterate; end
    if \w~present(place) then do; out~append("[" || place || "] does not exist!"); iterate; end
    if \w~isLink(place) then do; out~append("[" || place || "] is not a symbolic link!"); out~append("[" || place || "] was not created by authselect!"); iterate; end
    a = self~textOf(w, "/etc/authselect/" || name); b = self~textOf(w, "/var/lib/authselect/" || name)
    if a == .nil then do; out~append("[/etc/authselect/" || name || "] does not exist!"); iterate; end
    if a \== b then out~append("[/etc/authselect/" || name || "] has unexpected content!")
  end
  return out

::class CmdAuthselect subclass ShellCommand public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::constant does "security_config"
::method run
  use strict arg exec, argv, io
  w = exec~world; nl = "0a"x; verb = ""; if argv~items > 1 then verb = argv[2]
  force = .false; quiet = .false; names = .array~new
  do i = 3 to argv~items
    select
      when argv[i] == "--force" | argv[i] == "-f" then force = .true; when argv[i] == "--quiet" | argv[i] == "-q" then quiet = .true
      when argv[i] == "-a" | argv[i] == "--all" then nop
      when argv[i]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
      otherwise names~append(argv[i])
    end
  end
  if w~user \== "root", wordPos(verb, "select apply-changes enable-feature disable-feature") > 0 then do; self~err(io, "authselect" verb "can only be run as root!"); return 1; end
  now = .Authselect~current(w)
  select
    when verb == "current" then do
      if now == .nil then do; self~out(io, "No existing configuration detected." || nl); return 2; end
      self~out(io, "Profile ID:" now[1] || nl); if now[2]~items = 0 then self~out(io, "Enabled features: None" || nl)
      else do; self~out(io, "Enabled features:" || nl); do f over now[2]~makeArray~sort; self~out(io, "-" f || nl); end; end
      return 0
    end
    when verb == "check" then do
      if now == .nil then do; self~out(io, "System was not configured with authselect." || nl); return 2; end
      bad = .Authselect~changed(w); if bad~items = 0 then do; self~out(io, "Current configuration is valid." || nl); return 0; end
      self~say(io, bad); self~out(io, "Current configuration is not valid. It was probably modified outside authselect." || nl); return 3
    end
    when verb == "list" then do; self~out(io, .resources~list~makeString("L", nl) || nl); return 0; end
    when verb == "list-features" then do; if names~items \= 1 then return self~notModelled(exec, argv, io, "command"); if \.Authselect~exists(w, names[1]) then return self~noProfile(io); self~out(io, .Authselect~features(w, names[1])~makeString("L", nl) || nl); return 0; end
    when verb == "test" then do
      if names~items = 0 then return self~notModelled(exec, argv, io, "command"); if \.Authselect~exists(w, names[1]) then return self~noProfile(io)
      on = .set~new; do i = 2 to names~items; on~put(names[i]); end; self~out(io, .Authselect~test(w, names[1], on)); return 0
    end
    when verb == "select" then do
      if names~items = 0 then return self~notModelled(exec, argv, io, "command"); if \.Authselect~exists(w, names[1]) then return self~noProfile(io)
      on = .set~new; do i = 2 to names~items; on~put(names[i]); end
      st = self~unknown(io, w, names[1], on); if st then return 1
      bad = .Authselect~changed(w)
      if bad~items > 0 then do
        if \force then do
          self~say(io, bad)
          if now == .nil then self~err(io, "[error] File that needs to be overwritten was found" || nl || "[error] Refusing to activate profile unless this file is removed or overwrite is requested.")
          else self~err(io, "[error] Unexpected changes to the configuration were detected." || nl || "[error] Refusing to activate profile unless those changes are removed or overwrite is requested.")
          self~out(io, nl || "Some unexpected changes to the configuration were detected." || nl || "Use --force parameter if you want to overwrite these changes." || nl); return 4
        end
        if now \== .nil then self~say(io, bad)
      end
      if force then self~backup(w, io, quiet)
      .Authselect~writeAll(w, names[1], on)
      if \quiet then do
        self~out(io, 'Profile "' || names[1] || '" was selected.' || nl || "The following nsswitch maps are overwritten by the profile:" || nl)
        do m over .Authselect~maps(w, names[1], on); self~out(io, "-" m || nl); end
        need = self~needs(w, names[1], on); self~out(io, nl); if need \== "" then self~out(io, need || nl)
      end
      return 0
    end
    when verb == "apply-changes" then do
      if now == .nil then do; self~err(io, "[error] No existing configuration detected."); return 2; end
      bad = .Authselect~changed(w)
      if bad~items > 0 then do; self~say(io, bad); self~refuse(io); self~out(io, "Some unexpected changes to the configuration were detected. Use 'select' command instead." || nl); return 4; end
      .Authselect~writeAll(w, now[1], now[2]); self~out(io, "Changes were successfully applied." || nl); return 0
    end
    when verb == "enable-feature" | verb == "disable-feature" then do
      if now == .nil then do; self~err(io, "[error] No existing configuration detected."); return 2; end
      if names~items \= 1 then return self~notModelled(exec, argv, io, "command")
      how = "enable"; if verb == "disable-feature" then how = "disable"
      bad = .Authselect~changed(w); on = now[2]~copy
      if bad~items > 0 then do; self~say(io, bad); self~refuse(io); self~err(io, "Unable to" how "feature [17]: File exists"); return 4; end
      if how == "enable" then do
        on~put(names[1]); if self~unknown(io, w, now[1], on) then do; self~err(io, "Unable to enable feature [22]: Invalid argument"); return 1; end
      end
      else on~remove(names[1])
      .Authselect~writeAll(w, now[1], on); if how == "enable" then self~out(io, self~needs(w, now[1], on) || nl)
      return 0
    end
    otherwise return self~notModelled(exec, argv, io, "command")
  end
::method say; use strict arg io, bad; do b over bad; self~err(io, "[error]" b); end
::method refuse; use strict arg io; self~err(io, "[error] Unexpected changes to the configuration were detected." || "0a"x || "[error] Refusing to activate profile unless those changes are removed or overwrite is requested.")
::method noProfile; use strict arg io; self~err(io, "[error] Unable to get profile information [2]: No such file or directory"); return 1
::method unknown
  use strict arg io, w, profile, on
  have = .Authselect~features(w, profile)
  do f over on; if \have~hasItem(f) then do; self~err(io, "[error] Unknown profile feature [" || f || "]" || "0a"x || "[error] Unable to activate profile [" || profile || "] [22]: Invalid argument"); return .true; end; end
  return .false
::method needs
  use strict arg w, profile, on
  t = .Authselect~textOf(w, .Authselect~top || profile || "/REQUIREMENTS"); if t == .nil then return ""
  return .Authselect~tidy(.Authselect~render(t, on))
::method backup
  use strict arg w, io, quiet
  d = date("S"); name = d~left(4) || "-" || d~substr(5, 2) || "-" || d~right(2) || "-" || time("N")~changeStr(":", "-") || "." || time("L")~right(6); dir = "/var/lib/authselect/backups/" || name; w~mkdir(dir)
  do f over .Authselect~files; parse var f n place; t = .Authselect~textOf(w, place); if t \== .nil then .Authselect~own(w, w~file(dir || "/" || n, t)); end
  if \quiet then self~out(io, "Backup stored at" dir || "0a"x)

::resource list
- minimal	 Local users only for minimal installations
- sssd   	 Enable SSSD for system authentication (also for local users only)
- winbind	 Enable winbind for system authentication
::END
::resource nsswitch
# If you want to make changes to nsswitch.conf please modify
# /etc/authselect/user-nsswitch.conf and run 'authselect apply-changes'.
#
# Note that your changes may not be applied as they may be
# overwritten by selected profile. Maps set in the authselect
# profile takes always precedence and overwrites the same maps
# set in the user file. Only maps that are not set by the profile
# are applied from the user file.
#
# For example, if the profile sets:
#     passwd: sss files
# and /etc/authselect/user-nsswitch.conf contains:
#     passwd: files
#     hosts: files dns
# the resulting generated nsswitch.conf will be:
#     passwd: sss files # from profile
#     hosts: files dns  # from user file
::END
