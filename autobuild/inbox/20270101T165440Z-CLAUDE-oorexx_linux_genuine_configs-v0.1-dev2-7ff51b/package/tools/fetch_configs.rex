/* fetch_configs.rex -- gets the genuine configuration files of Linux packages from the distributions' own archives.
 * Architecture: Tom Dyer ("the config files must be genuine; create a script to obtain them").
 * Coding: Claude (Opus 5.6), 1 January 2027.
 *
 *   rexx tools/fetch_configs.rex [DISTRO ...] [--into DIR] [--check] [--work DIR]
 *
 * For each distribution of configs/sources.txt:
 *   1. the signed index of the archive (InRelease, or repomd.xml with its signature) is fetched and its signature checked;
 *   2. the package list is fetched and its SHA-256 compared with the signed index;
 *   3. each package is fetched and its SHA-256 compared with the package list;
 *   4. its files are unpacked in an empty folder. No script of the package is ever run;
 *   5. the files that are configuration (see wanted:) are copied as they are, byte for byte, warts included,
 *      and each one gets a line with its SHA-256 in configs/lock.txt.
 * A step that fails stops that distribution: nothing that was not verified is kept.
 * --check fetches again and says what differs from lock.txt; it changes nothing.
 *
 * Kit: curl, gpg, gpgv, sha256sum, xz, gzip, zstd, find; for apt: dpkg-deb; for rpm: rpm2cpio, cpio; and oorexx_logging (src in REXX_PATH). It is checked before the start.
 */
parse arg line
home = filespec("location", .context~package~name) || "../configs"
only = .array~new; into = home; check = .false; work = ""
words = line~space(1)~makeArray(" "); i = 1
do while i <= words~items
  select
    when words[i] == "--check" then check = .true
    when words[i] == "--into" then do; i = i + 1; into = words[i]; end
    when words[i] == "--work" then do; i = i + 1; work = words[i]; end
    when words[i]~left(2) == "--" then do; say "unknown option" words[i]; exit 2; end
    when words[i] \== "" then only~append(words[i])
    otherwise nop
  end
  i = i + 1
end
f = .ConfigFetcher~new(home, into, work, check)
exit f~run(only)

::requires "rxunixsys" LIBRARY

::requires "LoggingCore.cls"

/* a target of oorexx_logging: one line for each event */
::class FetchScreen
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute enabled get
::attribute scope get
::constant name "screen"
::method init; expose enabled scope; enabled = .true; scope = "INTERNAL"
::method accept
  use strict arg event
  say event~occurredAt~substr(10, 8) event~levelName~left(5) event~payload
  return .true

::class ConfigFetcher
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"

::method init
  expose home into work check lock bad logger
  use strict arg home, into, work, check
  lock = .array~new; bad = 0
  /* the progress goes through the estate's logging framework; the target writes it on the screen */
  service = .LogService~new("linux-configs"); screen = .FetchScreen~new; service~addTarget(screen)
  service~addRule(.LogRule~new("fetch-progress", "linux-configs", self~class~id, "FETCH", "INTERNAL", "INTERNAL", .Log~INFO, .nil, .array~of(screen~name)))
  logger = service~loggerFor(self, "FETCH")

::method log
  expose logger
  use strict arg text
  level = .Log~INFO; if text~pos("STOPPED") > 0 | text~pos("NOT FETCHED") > 0 | text~pos("not good") > 0 | text~pos("does not") > 0 | text~pos("KIT:") > 0 then level = .Log~ERROR
  ignore = logger~log(level, text)

/* run a command; its lines, or .nil when its exit code is not 0 */
::method sh
  use strict arg command
  out = .array~new; err = .array~new
  address system command with output using (out) error using (err)
  if rc = 0 then return out
  do e over err; say "      " e; end
  return .nil

::method q class
  use strict arg s
  return "'" || s~changeStr("'", "'\''") || "'"

::method read class
  use strict arg path
  s = .stream~new(path); if s~open("read") \== "READY:" then return .nil
  n = s~chars; d = ""; if n > 0 then d = s~charIn(1, n)
  s~close
  return d

::method shaOf
  use strict arg path
  r = self~sh("sha256sum --" .ConfigFetcher~q(path))
  if r == .nil then return ""
  return r[1]~word(1)~strip("L", "\")

::method get
  use strict arg url, file
  /* three tries: a mirror may drop a connection */
  do n = 1 to 3
    r = self~sh("curl -sSfL --max-time 600 -o" .ConfigFetcher~q(file) "--" .ConfigFetcher~q(url))
    if r \== .nil then return .true
    call syssleep n
  end
  self~log("  NOT FETCHED" url)
  return .false

::method run
  expose home into work check lock bad
  use strict arg only
  do tool over .array~of("curl", "gpg", "gpgv", "sha256sum", "xz", "gzip", "zstd", "find", "dpkg-deb", "rpm2cpio", "cpio")
    if self~sh("command -v" tool) == .nil then do; self~log("KIT: " tool "is missing; nothing was done"); return 2; end
  end
  if work == "" then do; r = self~sh("mktemp -d"); work = r[1]; mine = .true; end
  else do; mine = .false; r = self~sh("mkdir -p" .ConfigFetcher~q(work)); end
  text = .ConfigFetcher~read(home || "/sources.txt")
  wantNames = .set~new; distros = .array~new; repos = .directory~new; want = .directory~new
  do line over text~makeArray("0a"x)
    if line~left(1) == "#" | line~strip == "" then iterate
    parse var line kind distro rest
    if kind == "names" then do; do d over line~subWord(2)~makeArray(" "); wantNames~put(d); end; iterate; end
    if kind == "repo" then do        /* a distribution may have several archives; the first that has a package gives it */
      if \repos~hasIndex(distro) then do; repos[distro] = .array~new; distros~append(distro); end
      repos[distro]~append(rest)
    end
    else do p over rest~space(1)~makeArray(" ")
      if \want~hasIndex(distro) then want[distro] = .array~new
      want[distro]~append(p)
    end
  end
  /* what was there for the other distributions stays */
  before = .array~new
  if stream(into || "/lock.txt", "c", "query exists") \== "" then before = .ConfigFetcher~read(into || "/lock.txt")~makeArray("0a"x)
  done = .set~new
  do distro over distros
    if only~items > 0, \only~hasItem(distro) then iterate
    self~log("===" distro)
    n = lock~items; archives = .array~new; ok = .true
    do r over repos[distro]
      parse var r kind base index key .
      if kind == "apt" then x = self~openApt(distro, archives~items + 1, base, index, key); else x = self~openRpm(distro, archives~items + 1, base, key)
      if x == .nil then do; ok = .false; leave; end
      archives~append(x)
    end
    if ok then ok = self~packages(distro, archives, want[distro])
    if ok, wantNames~hasIndex(distro), \check then self~names(distro, archives)
    if \ok then do
      self~log("===" distro "STOPPED; its old files and lock lines stay"); bad = bad + 1
      do while lock~items > n; lock~delete(lock~items); end
      iterate
    end
    done~put(distro)
    if \check then self~keep(distro, n)
  end
  code = 0; if bad > 0 then code = 1
  if check then do; if self~compare(before, done) then code = 1; end
  else do
    all = .array~of("# configs/lock.txt -- what tools/fetch_configs.rex fetched and verified. Made by that script; do not edit.", "# package DISTRO NAME VERSION SHA256 URL   |   index DISTRO how it was signed", "# file DISTRO NAME MODE SHA256 PATH   |   dir DISTRO NAME MODE PATH   |   link DISTRO NAME PATH -> TARGET   |   holds DISTRO NAME PATH (a program or a module; the name only)   |   absent DISTRO NAME")
    do l over before
      if l~left(1) == "#" | l == "" then iterate
      if \done~hasIndex(l~word(2)) then all~append(l)
    end
    do l over lock; all~append(l); end
    s = .stream~new(into || "/lock.txt"); s~open("write replace")
    do l over all; s~charOut(l || "0a"x); end
    s~close
    self~log("lock.txt:" all~items "lines")
  end
  if mine then r = self~sh("rm -rf --" .ConfigFetcher~q(work))
  return code

/* a Debian-style archive */
::method openApt
  expose work lock
  use strict arg distro, number, base, index, keyring
  parse var index suite "," component
  w = work || "/" || distro || "/" || number; r = self~sh("mkdir -p" .ConfigFetcher~q(w))
  if \self~get(base || "/dists/" || suite || "/InRelease", w || "/InRelease") then return .nil
  /* as apt does: one good signature by a key of the keyring is enough, a signature by a key that the keyring has not
     is passed over (the archive signs with the keys of the next release too), a bad one ends it */
  r = self~sh("gpgv --status-fd 1 --keyring" keyring .ConfigFetcher~q(w || "/InRelease") "2>/dev/null || true")
  good = 0; wrong = 0
  do l over r
    if l~word(2) == "VALIDSIG" then good = good + 1
    if wordPos(l~word(2), "BADSIG EXPSIG EXPKEYSIG REVKEYSIG") > 0 then wrong = wrong + 1
  end
  if good = 0 | wrong > 0 then do; self~log("  the signature of InRelease is not good"); return .nil; end
  lock~append("index" distro base suite component "InRelease signature good, keyring" filespec("name", keyring))
  rel = .ConfigFetcher~read(w || "/InRelease")
  name = component || "/binary-amd64/Packages.xz"
  sha = ""
  mark = "0a"x || "SHA256:" || "0a"x
  parse var rel . (mark) sums
  do l over sums~makeArray("0a"x)
    if l~word(3) == name then do; sha = l~word(1); leave; end
    if l~left(1) \== " " then leave
  end
  if \self~get(base || "/dists/" || suite || "/" || name, w || "/Packages.xz") then return .nil
  if sha == "" | self~shaOf(w || "/Packages.xz") \== sha then do; self~log("  the package list does not match the signed index"); return .nil; end
  r = self~sh("xz -dkf" .ConfigFetcher~q(w || "/Packages.xz"))
  list = "0a0a"x || .ConfigFetcher~read(w || "/Packages")
  return .array~of("apt", base, list)

::method field class
  use strict arg para, name
  mark = "0a"x || name || ": "; nl = "0a"x
  parse var para (mark) v (nl)
  return v

/* an rpm-md archive */
::method openRpm
  expose work lock
  use strict arg distro, number, base, key
  parse var key keyUrl "," finger
  w = work || "/" || distro || "/" || number; r = self~sh("mkdir -p" .ConfigFetcher~q(w || "/gpg"))
  r = self~sh("chmod 700" .ConfigFetcher~q(w || "/gpg"))
  gpg = "gpg --batch --quiet --homedir" .ConfigFetcher~q(w || "/gpg")
  do n over .array~of("repomd.xml", "repomd.xml.asc")
    if \self~get(base || "/repodata/" || n, w || "/" || n) then return .nil
  end
  if \self~get(keyUrl, w || "/key") then return .nil
  r = self~sh(gpg "--show-keys --with-colons" .ConfigFetcher~q(w || "/key"))
  if r == .nil then return .nil
  have = .false
  do l over r; if l~left(4) == "fpr:", l~pos(":" || finger || ":") > 0 then have = .true; end
  if \have then do; self~log("  the key has not the fingerprint" finger); return .nil; end
  r = self~sh(gpg "--import" .ConfigFetcher~q(w || "/key"))
  r = self~sh(gpg "--status-fd 1 --verify" .ConfigFetcher~q(w || "/repomd.xml.asc") .ConfigFetcher~q(w || "/repomd.xml"))
  good = .false
  if r \== .nil then do l over r
    if l~word(2) == "VALIDSIG", l~wordPos(finger) > 0 then good = .true
  end
  if \good then do; self~log("  the signature of repomd.xml is not good"); return .nil; end
  lock~append("index" distro base "repomd.xml signature good, key" finger)
  md = .ConfigFetcher~read(w || "/repomd.xml")
  parse var md '<data type="primary">' d "</data>"
  parse var d '<checksum type="' kind '">' sha "</checksum>"; parse var d '<location href="' href '"'
  if \self~get(base || "/" || href, w || "/primary.gz") then return .nil
  r = self~sh(kind || "sum --" .ConfigFetcher~q(w || "/primary.gz"))
  if r == .nil then return .nil
  if r[1]~word(1) \== sha then do; self~log("  the package list does not match the signed index"); return .nil; end
  select
    when href~right(4) == ".zst" then unpack = "zstd -dcq"
    when href~right(3) == ".xz" then unpack = "xz -dc"
    when href~right(3) == ".gz" then unpack = "gzip -dc"
    otherwise do; self~log("  the package list does not have a packing that is known:" href); return .nil; end
  end
  if self~sh(unpack .ConfigFetcher~q(w || "/primary.gz") ">" .ConfigFetcher~q(w || "/primary")) == .nil then return .nil
  list = .ConfigFetcher~read(w || "/primary")
  return .array~of("rpm", base, list)

/* where a package is: Directory version, url, kind and sum of its checksum; .nil: not in this archive */
::method find class
  use strict arg archive, p
  base = archive[2]; list = archive[3]; d = .directory~new
  if archive[1] == "apt" then do
    at = list~pos("0a0a"x || "Package: " || p || "0a"x); if at = 0 then return .nil
    stop = list~pos("0a0a"x, at + 2); if stop = 0 then stop = list~length
    para = list~substr(at + 1, stop - at)
    d["version"] = self~field(para, "Version"); d["url"] = base || "/" || self~field(para, "Filename"); d["kind"] = "sha256"; d["sum"] = self~field(para, "SHA256"); return d
  end
  at = 1; best = -1; entry = ""
  do forever
    at = list~pos("<name>" || p || "</name>", at); if at = 0 then leave
    stop = list~pos("</package>", at); e = list~substr(at, stop - at); at = stop
    parse var e "<arch>" arch "</arch>"; parse var e 'build="' built '"'; parse var e '" rel="' rel '"'
    if arch \== "x86_64", arch \== "noarch" then iterate
    /* Red Hat keeps newer streams of a package as modules beside the one that an installation takes */
    if rel~pos(".module") > 0 then iterate
    if built > best then do; best = built; entry = e; end
  end
  if entry == "" then return .nil
  parse var entry '<version epoch="' . '" ver="' ver '" rel="' rel '"'
  parse var entry '<checksum type="' kind '"' . ">" sum "</checksum>"; parse var entry '<location href="' href '"'
  d["version"] = ver || "-" || rel; d["url"] = base || "/" || href; d["kind"] = kind; d["sum"] = sum
  return d

/* the names of all packages of the archives: what an installer finds and what it does not */
::method names
  expose into lock
  use strict arg distro, archives
  all = .set~new
  do a over archives
    rest = a[3]; mark = "<name>"; stop = "</name>"; if a[1] == "apt" then do; mark = "0a"x || "Package: "; stop = "0a"x; end
    do while rest~pos(mark) > 0; parse var rest (mark) n (stop) rest; all~put(n); end
  end
  ignore = self~sh("mkdir -p" .ConfigFetcher~q(into || "/names")); f = into || "/names/" || distro || ".txt"; s = .stream~new(f); s~open("write replace"); do n over all~makeArray~sort; s~charOut(n || "0a"x); end; s~close
  lock~append("names" distro all~items self~shaOf(f)); self~log("  " all~items "names of packages")
::method packages
  expose work lock
  use strict arg distro, archives, want
  w = work || "/" || distro
  do p over want
    d = .nil; deb = .false
    do a over archives; if d == .nil then do; d = .ConfigFetcher~find(a, p); deb = (a[1] == "apt"); end; end
    if d == .nil then do; self~log("  " p "is not in these archives"); lock~append("absent" distro p); iterate; end
    file = w || "/" || p || ".pkg"
    if \self~get(d["url"], file) then return .false
    r = self~sh(d["kind"] || "sum --" .ConfigFetcher~q(file)); if r == .nil then return .false
    if r[1]~word(1) \== d["sum"] then do; self~log("  " p "does not match its checksum"); return .false; end
    tree = self~fresh(w || "/x/" || p); links = .directory~new
    if deb then do
      if self~sh("dpkg-deb -x" .ConfigFetcher~q(file) .ConfigFetcher~q(tree)) == .nil then return .false
      /* the links are read in the list of the package: a careful tar does not make one that points out of the folder */
      r = self~sh("dpkg-deb -c" .ConfigFetcher~q(file)); if r == .nil then return .false
      do l over r; if l~left(1) == "l" then do; parse var l . . . . . "./" path " -> " to; links["/" || path] = to; end; end
      /* the install script is kept as text, where a Debian machine keeps it: it says which files the installation makes. It is never run */
      info = tree || "/var/lib/dpkg/info"; c = w || "/c/" || p
      if self~sh("mkdir -p" .ConfigFetcher~q(info) .ConfigFetcher~q(w || "/c") "&& rm -rf" .ConfigFetcher~q(c) "&& dpkg-deb -e" .ConfigFetcher~q(file) .ConfigFetcher~q(c)) == .nil then return .false
      do x over .array~of("postinst", "conffiles"); if stream(c || "/" || x, "c", "query exists") \== "" then r = self~sh("cp" .ConfigFetcher~q(c || "/" || x) .ConfigFetcher~q(info || "/" || p || "." || x)); end
    end
    else if self~sh("cd" .ConfigFetcher~q(tree) "&& rpm2cpio" .ConfigFetcher~q(file) "| cpio -idm --quiet --no-absolute-filenames") == .nil then return .false
    lock~append("package" distro p d["version"] self~shaOf(file) d["url"])
    self~take(distro, p, tree, links)
    self~log("  " p d["version"] "verified")
  end
  return .true

::method fresh
  use strict arg dir
  r = self~sh("rm -rf --" .ConfigFetcher~q(dir) "&& mkdir -p" .ConfigFetcher~q(dir))
  return dir

/* is this file configuration? what the administrator edits, what the package starts from, and its unit files */
::method wanted class
  use strict arg path
  if path~left(5) == "/etc/" then return .true
  if path~left(19) == "/var/lib/dpkg/info/" then return .true
  if path~left(9) == "/usr/etc/" then return .true
  do pre over .array~of("/lib/systemd/system/", "/usr/lib/systemd/system/", "/usr/share/pam/", "/usr/share/pam-configs/", "/usr/share/fillup-templates/", "/usr/share/base-passwd/", "/usr/share/base-files/", "/usr/lib/pam.d/", "/usr/share/libc-bin/", "/usr/share/openssh/", "/usr/share/authselect/", "/usr/share/crypto-policies/DEFAULT/", "/usr/lib/os-release", "/var/lib/named/", "/var/named/")
    if path~left(pre~length) == pre then return .true
  end
  if path~left(15) == "/usr/share/doc/", path~right(10) == "/copyright" then return .true
  if path~left(20) == "/usr/share/licenses/" then return .true
  return .false

/* a program, a module of PAM or of Apache: only its name is kept, so that the machine knows what is there and what is not */
::method held class
  use strict arg path
  do pre over .array~of("/bin/", "/sbin/", "/usr/bin/", "/usr/sbin/")
    if path~left(pre~length) == pre, path~pos("/", pre~length + 1) = 0 then return .true
  end
  if path~right(3) == ".so" then do
    if path~pos("/security/pam_") > 0 then return .true
    if path~pos("/apache2") > 0 | path~pos("/httpd/modules/") > 0 then return .true
    if path~pos("/libnss_") > 0 then return .true
  end
  return path~pos("/libnss_") > 0

/* read the tree: regular files and links only, nothing above 300000 bytes */
::method take
  expose lock work
  use strict arg distro, p, tree, links
  r = self~sh("cd" .ConfigFetcher~q(tree) "&& find . \( -type f -o -type l -o \( -type d -path './etc/*' \) \) -printf '%y\t%m\t%s\t/%P\t%l\n'")
  tab = "09"x
  lines = .array~new
  do l over r
    parse var l y (tab) mode (tab) size (tab) path (tab) target
    if links~hasIndex(path) then do; y = "l"; target = links[path]; end
    if .ConfigFetcher~held(path) then do; lines~append("holds" distro p path); iterate; end
    if \.ConfigFetcher~wanted(path) then iterate
    if path~pos("/../") > 0 | path~pos(" ") > 0 then iterate
    if y == "d" then do; lines~append("dir" distro p mode~right(4, "0") path); iterate; end
    if y == "l" then do; lines~append("link" distro p path "->" target); iterate; end
    if size > 300000 then iterate
    lines~append("file" distro p mode~right(4, "0") self~shaOf(tree || path) path)
  end
  lines~sortWith(.CaselessComparator~new)
  do l over lines; lock~append(l); end

/* copy what was taken for a distribution; the folder of that distribution is made new */
::method keep
  expose into work lock
  use strict arg distro, from
  dir = self~fresh(into || "/files/" || distro)
  n = 0
  do i = from + 1 to lock~items
    parse value lock[i] with kind . p mode . path
    if kind \== "file" then iterate
    to = dir || "/" || p || path
    r = self~sh("mkdir -p" .ConfigFetcher~q(filespec("location", to)) "&& cp --" .ConfigFetcher~q(work || "/" || distro || "/x/" || p || path) .ConfigFetcher~q(to) "&& chmod 644" .ConfigFetcher~q(to))
    if r == .nil then self~log("  not copied:" path); else n = n + 1
  end
  self~log("  " n "files kept")

/* --check: what the archives have now, against lock.txt */
::method compare
  expose lock
  use strict arg before, done
  old = .set~new; new = .set~new; differs = .false
  do l over before; if done~hasIndex(l~word(2)) then old~put(l); end
  do l over lock; new~put(l); end
  do l over before; if done~hasIndex(l~word(2)), \new~hasIndex(l) then do; say "- " l; differs = .true; end; end
  do l over lock; if \old~hasIndex(l) then do; say "+ " l; differs = .true; end; end
  if \differs then self~log("nothing differs from lock.txt")
  return differs
