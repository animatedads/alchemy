/* test_distros.rex -- the virtual systems and their package managers.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Facts per distribution: Gemini's tables (given by Tom, 2026-12-21);
 * package data: each distribution's own index (oorexx_slam_pkgdb).
 *
 * Without catalogues (SLAM_PKGDB unset): which system has which tools,
 * python vs python3, PEP 668 refusing a bare pip install.
 * With catalogues: real dependency trees, refused removals, owners of
 * files, versions taken from the index.
 */
fails = 0
haveDb = value("SLAM_PKGDB", , "ENVIRONMENT") \== ""
cases = .array~new
/* system, command, want status, text that must be in stdout+stderr, needs catalogue */
cases~append(.array~of("Debian 12 bookworm", "zypper lr", 127, "command not found", 0))
cases~append(.array~of("openSUSE Leap 15.6", "apt-get update", 127, "command not found", 0))
cases~append(.array~of("Fedora 43", "pacman -Q bash", 127, "command not found", 0))
cases~append(.array~of("Debian 12 bookworm", "python --version", 127, "command not found", 0))
cases~append(.array~of("Fedora 43", "command -v python", 0, "python", 0))
cases~append(.array~of("Ubuntu 24.04 noble", "pip install requests", 1, "externally-managed-environment", 0))
cases~append(.array~of("Ubuntu 24.04 noble", "pip install --break-system-packages requests", 0, "", 0))
cases~append(.array~of("Arch Linux", "VIRTUAL_ENV=/srv/x/venv pip install requests", 0, "", 0))
cases~append(.array~of("Fedora 43", "getenforce", 0, "Enforcing", 0))
cases~append(.array~of("Debian 12 bookworm", "apt-get install nginx", 0, "nginx-common", 1))
cases~append(.array~of("Debian 12 bookworm", "apt-get install no-such-pkg", 100, "Unable to locate package", 1))
cases~append(.array~of("Debian 12 bookworm", "dpkg -r libc6", 1, "dependency problems", 1))
cases~append(.array~of("Debian 12 bookworm", "python3 --version", 0, "Python 3.11.2", 1))
cases~append(.array~of("Debian 12 bookworm", "gcc --version", 0, "12.2.0", 1))
cases~append(.array~of("openSUSE Leap 15.6", "zypper in nginx", 0, "NEW packages", 1))
cases~append(.array~of("openSUSE Leap 15.6", "rpm -qf /usr/bin/zypper", 0, "zypper-", 1))
cases~append(.array~of("openSUSE Leap 15.6", "rpm -e glibc", 1, "Failed dependencies", 1))
cases~append(.array~of("openSUSE Leap 15.6", "rpm -q bash", 0, "bash-4.4", 1))
cases~append(.array~of("openSUSE Leap 15.6", "zypper in no-such-pkg", 104, "No provider", 1))
cases~append(.array~of("Fedora 43", "dnf install nginx", 0, "Complete!", 1))
cases~append(.array~of("Fedora 43", "dnf install no-such-pkg", 1, "No match for argument", 1))
cases~append(.array~of("Arch Linux", "pacman -S nginx", 0, "nginx", 1))
cases~append(.array~of("Arch Linux", "pacman -R glibc", 1, "breaks dependency", 1))
cases~append(.array~of("Arch Linux", "pacman -S nosuch", 1, "target not found", 1))
cases~append(.array~of("Ubuntu 24.04 noble", "python3 --version", 0, "Python 3.12", 1))
/* Tumbleweed (snapshot 2026-12-20): providers chosen as zypper does */
cases~append(.array~of("openSUSE Tumbleweed", "zypper in nginx", 0, "NEW packages", 1))
cases~append(.array~of("openSUSE Tumbleweed", "python3 --version", 0, "Python 3.13", 1))
cases~append(.array~of("openSUSE Tumbleweed", "gcc --version", 0, "16.2", 1))
cases~append(.array~of("openSUSE Tumbleweed", "rpm -qf /usr/bin/zypper", 0, "zypper-", 1))
cases~append(.array~of("openSUSE Tumbleweed", "rpm -e glibc", 1, "Failed dependencies", 1))
cases~append(.array~of("openSUSE Tumbleweed", "rpm -q bash", 0, "bash-5.3", 1))
cases~append(.array~of("openSUSE Tumbleweed", "firewall-cmd --state", 0, "running", 0))
/* from a real Tumbleweed (Tom Dyer's, 21 December 2026): a report told him to
   run the pip line; it fails there, and the distribution has the package */
cases~append(.array~of("openSUSE Tumbleweed", "python3 -m pip install --user libclang", 1, "externally-managed-environment", 0))
cases~append(.array~of("openSUSE Tumbleweed", "zypper in python3-clang", 0, "python3-clang23", 1))
ran = 0
do c over cases
  if c[5] = 1, \haveDb then iterate
  ran = ran + 1
  w = .ShellWorld~fromContext(c[1] || ". Shell is Bash. Working directory is /srv/x.")
  r = .ShellExec~new(w)~run(c[2])
  text = r~out || r~err
  if r~status \= c[3] | (c[4] \== "" & text~pos(c[4]) = 0) then do
    say "  FAIL" c[1] "|" c[2] "| status" r~status "|" text~changestr("0a"x, " / ")~left(120)
    fails = fails + 1
  end
end
note = ""
if \haveDb then note = "(SLAM_PKGDB not set: package-data cases skipped)"
if fails = 0 then do; say "PASS test_distros:" ran "cases" note; exit 0; end
say "FAIL test_distros" fails; exit 1
::requires "ShellExec.cls"
