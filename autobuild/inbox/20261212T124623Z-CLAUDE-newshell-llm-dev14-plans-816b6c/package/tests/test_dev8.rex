/* test_dev8.rex ROOT - newshell_llm v0.1-dev8: SystemPackager, Storage and
   XtpGrid (Network~xtp, Mu~packages/storage/grid).
   Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
   The real package manager and df of the test host are used where present; the
   rpm/dnf path, the grid's sysfs, systemctl and journalctl use fixtures in
   tests/fixtures/dev8 (the grid data is from the MI rehearsal of 7 Dec 2026). */
use strict arg root
fx = root'/tests/fixtures/dev8'
work = root'/build/dev8'
'rm -rf' work
'mkdir -p' work

/* ---- SystemPackager on this host ---- */
pkg = .SystemPackager~new
say 'host packager:' pkg~distro pkg~kind pkg~manager
if pkg~kind == '' then say 'SKIP host packager checks: distro not known'
else do
  call check pkg~installed('bash'), 'host: bash is installed ('pkg~version('bash')')'
  call check \pkg~installed('no-such-package-zz9'), 'host: no-such-package-zz9 is not installed'
  rows = pkg~check('bash no-such-package-zz9')
  call check rows~items~items = 2 & rows~items[1]~installed & \rows~items[2]~installed, 'host: check gives a row per name'
end
call raises 'host: a name with a shell character is refused', .SystemPackager~new, 'installed', 'bash;id'

/* ---- SystemPackager, rpm path with fake rpm and dnf ---- */
state = work'/pkg.state'; plog = work'/pkg.log'
call put state, 'bash'
call value 'FAKE_PKG_STATE', state, 'ENVIRONMENT'
call value 'FAKE_PKG_LOG', plog, 'ENVIRONMENT'
call value 'NEWSHELL_RPM', fx'/fake_rpm.sh', 'ENVIRONMENT'
call value 'NEWSHELL_DNF', fx'/fake_dnf.sh', 'ENVIRONMENT'
alma = .SystemPackager~new(fx'/os-release-alma')
call check alma~distro == 'almalinux' & alma~kind == 'rpm' & alma~manager == 'dnf', 'AlmaLinux: rpm and dnf'
call check alma~installed('bash') & alma~version('bash') == '1.0-1.el10', 'rpm: bash installed, version 1.0-1.el10'
call check \alma~installed('qemu-kvm'), 'rpm: qemu-kvm not installed yet'
row = alma~install('qemu-kvm')
call check row~installed & alma~installed('qemu-kvm'), 'install(qemu-kvm) through dnf, then installed'
call check readFile(plog) == '-y install qemu-kvm', 'dnf got argv -y install qemu-kvm'
alma~remove('qemu-kvm')
call check \alma~installed('qemu-kvm'), 'remove(qemu-kvm) through dnf'
call raises 'install refuses a name with a space', alma, 'install', 'qemu-kvm; reboot'
call check shellProtectedMethods(.SystemPackager)~makeString('L', ' ') == 'install remove', 'install and remove are the protected methods'

/* ---- Storage ---- */
st = .Storage~new
r = st~free('/')
call check r~freeMb > 0 & r~sizeMb >= r~freeMb & r~mount \== '', 'free(/): freeMb' r~freeMb 'of' r~sizeMb 'on' r~mount
call check st~freeMb('/') = r~freeMb, 'freeMb(/) is the same number'
call check st~mounts~items~items >= 1, 'mounts lists' st~mounts~items~items 'filesystem(s)'
call check st~memoryMb > 0 & st~cpus > 0, 'host memoryMb' st~memoryMb 'cpus' st~cpus 'kvm' st~kvm
call raises 'free refuses a path with a shell character', st, 'free', '/tmp;id'
fake = .Storage~new(fx, work'/no-kvm')
call check fake~memoryMb = 15956 & fake~memoryFreeMb = 15345 & fake~swapMb = 4095, 'fixture meminfo: 15956 MB, 15345 MB available, 4095 MB swap'
call check fake~cpus = 2 & fake~kvm = .false, 'fixture cpuinfo: 2 cpus; no /dev/kvm'
call check shellProtectedMethods(.Storage)~items = 0, 'Storage has no protected methods'

/* ---- XtpGrid with a fixture sysfs, systemctl and journalctl ---- */
sys = work'/sys'
'mkdir -p' sys'/rexxos-xtp0/brif/xtp0001' sys'/xtp0001' sys'/xtp0002' sys'/eth0'
call put sys'/rexxos-xtp0/operstate', 'up'
call put sys'/xtp0001/operstate', 'unknown'
call put sys'/xtp0002/operstate', 'down'
call put sys'/eth0/operstate', 'up'
ulog = work'/units.log'
call value 'FAKE_UNIT_LOG', ulog, 'ENVIRONMENT'
call value 'NEWSHELL_SYSTEMCTL', fx'/fake_grid_systemctl.sh', 'ENVIRONMENT'
call value 'NEWSHELL_JOURNALCTL', fx'/fake_journalctl.sh', 'ENVIRONMENT'
x = .Network~new~xtp(sys, fx'/grid')
call check x~class~id == 'XTPGRID', 'Network~xtp gives an XtpGrid'
call check x~bridgeState == 'up', 'bridge rexxos-xtp0 is up'
call check x~tapCount = 2 & x~attachedCount = 1, 'two TAPs, one attached to the bridge'
t = x~taps~items
call check t[1]~name == 'xtp0001' & t[1]~attached & \t[2]~attached, 'xtp0001 attached, xtp0002 not'
call check x~units~items~items = 3 & x~unitsActive = 2, 'three rexxos units, two active'
regs = x~registrations('MU-ED209T')~items
call check regs~items = 2, 'two registration records'
call check regs[1]~node == 'MN1-ED209T' & regs[1]~state == 'REGISTERED' & regs[1]~mac == '02:52:00:01:01:01', 'MN1-ED209T REGISTERED from 02:52:00:01:01:01'
call check x~heartbeatAcks('MN1-ED209T') = 5, 'MN1 has 5 HEARTBEAT-ACKs in its journal'
call check x~cryptoProvider('MN1-ED209T') == 'foreign.openssl.crypto', 'MN1 reports FAST crypto'
m1 = x~mi('MN1-ED209T')
call check m1~mu == 'MU-ED209T' & m1~unit == 'active' & m1~registered & m1~heartbeatAcks > 0, 'mi(MN1): active, registered, heartbeat acks'
call check m1~links == '0/1' & \m1~healthy, 'dev10: the 7 Dec journal (before fix F4) shows MN1 to MN2 down (0/1), so MN1 is not healthy'
m2 = x~mi('MN2-ED209T')
call check m2~unit == 'inactive' & \m2~healthy, 'mi(MN2): unit inactive, so not healthy'
call check x~mis('MU-ED209T')~items~items = 2, 'mis(MU-ED209T) lists both'
call check x~startUnit('rexxos-mi@MN2-ED209T') == 'inactive', 'startUnit returns the unit state after'
call check readFile(ulog) == 'start rexxos-mi@MN2-ED209T.service', 'systemctl got argv start rexxos-mi@MN2-ED209T.service'
call raises 'startUnit refuses a unit that is not a grid unit', x, 'startUnit', 'sshd'
call raises 'registrations refuses a path in the MU name', x, 'registrations', '../etc'
call check shellProtectedMethods(.XtpGrid)~makeString('L', ' ') == 'startunit stopunit', 'startUnit and stopUnit are the protected methods'
call check x~asJson~pos('"bridgeState":"up"') > 0, 'asJson carries the fields'

/* ---- Mu gives them ---- */
mu = .Mu~new
call check mu~packages~class~id == 'SYSTEMPACKAGER' & mu~storage~class~id == 'STORAGE' & mu~grid~class~id == 'XTPGRID', 'mu~packages, mu~storage, mu~grid'

/* ---- protected calls are logged through oorexx_logging ---- */
logPath = value('NEWSHELL_LOG',, 'ENVIRONMENT')
if logPath \== '' then do
  text = readFile(logPath)
  call check text~pos('PACKAGE_INSTALL start qemu-kvm via dnf') > 0 & text~pos('GRID_UNIT_START exit 0 rexxos-mi@MN2-ED209T') > 0, 'install and startUnit are in the NewShell log'
end
else say 'SKIP log check: NEWSHELL_LOG not set'
/* ---- dev9: an MI's journal is read for its running instance only ---- */
call value 'FAKE_INVOCATION', '4f1c2b9e0d3a4c5b8e7f6a1b2c3d4e5f', 'ENVIRONMENT'
call check x~heartbeatAcks('MN1-ED209T') = 2, 'dev9: acks counted for the running instance only (InvocationID): 2'
call check x~cryptoProvider('MN1-ED209T') == 'foreign.openssl.crypto', 'dev9: crypto read from the running instance'
/* dev10: MI-to-MI links (R11) */
call check x~links('MN1-ED209T') == '1/1' & x~mi('MN1-ED209T')~linksUp, 'dev10: links read from the last GRID NODE LINKS line: 1/1'
call value 'FAKE_INVOCATION', '0a0b0c0d0e0f0a1b2c3d4e5f6a7b8c9d', 'ENVIRONMENT'
m = x~mi('MN1-ED209T')
call check m~links == '0/1' & \m~linksUp & \m~healthy, 'dev10: an MI whose peer link is down (0/1) is not healthy'
call value 'FAKE_INVOCATION', '', 'ENVIRONMENT'
call value 'FAKE_JOURNAL_BIG', '1', 'ENVIRONMENT'
call raises 'dev9: a journal past the output cap raises instead of counting 0', x, 'heartbeatAcks', 'MN1-ED209T'
call value 'FAKE_JOURNAL_BIG', '', 'ENVIRONMENT'
/* dev11 (G5.3): the MU's job store; fixture records are from the ED209T rehearsal of 8 Dec 2026 */
d = x~jobs('MU-ED209T')
call check d['READABLE'] & d['DONE'] = 2 & d['FAILED'] = 1 & d['LEASED'] = 1 & d['PENDING'] = 0 & d['LATE'] = 0, 'dev11: jobs counts done 2, failed 1, leased 1'
j = x~job('MU-ED209T', 'J20261208232330-d52eaa')
call check j~state == 'DONE' & j~node == 'MN2-ED209T' & j~rc == '0' & j~receipt == 'xfer-GRID.MN.MN2-ED209T-316242-1', 'dev11: a done job: node, rc 0 and its Queue Fabric receipt'
j = x~job('MU-ED209T', 'J20261208233417-4762e3')
call check j~state == 'DONE' & j~rc == '7' & \j~timedOut, 'dev11: a job that failed on purpose: rc 7, not timed out'
j = x~job('MU-ED209T', 'J20261208235959-aaaaaa')
call check j~state == 'LEASED' & j~node == 'MN1-ED209T' & j~attempt == '2', 'dev11: a leased job names its MI and attempt'
call check x~job('MU-ED209T', 'J20261208232811-397ae5')~state == 'FAILED', 'dev11: a job whose leases ran out is FAILED'
call check x~job('MU-ED209T', 'J20990101000000-000000')~state == 'UNKNOWN', 'dev11: an unknown id is UNKNOWN'
call raises2 'dev11: a job id with a path is refused', x, 'job', 'MU-ED209T', '../done/x'
say 'TEST_DEV8: ALL OK'
exit 0

raises: procedure
  use strict arg label, target, msg, arg1
  signal on syntax name raised
  target~send(msg, arg1)
  say 'FAILED:' label '(no error)'; exit 85
raised:
  say 'ok  ' label '('condition('O')~message~left(70)')'
  return

raises2: procedure
  use strict arg label, target, msg, arg1, arg2
  signal on syntax name raised2
  target~send(msg, arg1, arg2)
  say 'FAILED:' label '(no error)'; exit 85
raised2:
  say 'ok  ' label '('condition('O')~message~left(70)')'
  return

put: procedure
  use strict arg path, text
  s = .Stream~new(path); s~open('WRITE REPLACE'); s~lineOut(text); s~close
  return

readFile: procedure
  use strict arg path
  s = .Stream~new(path); s~open('READ')
  text = s~charIn(1, s~chars)~strip('T', '0a'x)
  s~close
  return text

check: procedure
  use arg ok, label
  if \ok then do; say 'FAILED:' label; exit 85; end
  say 'ok  ' label
  return

::requires 'ShellSystem.cls'
::requires 'ShellNet.cls'
::requires 'ShellHost.cls'
