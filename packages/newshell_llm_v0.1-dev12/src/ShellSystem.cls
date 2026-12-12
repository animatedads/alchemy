/* ShellSystem.cls - a node's packages, storage and grid XTP as shell objects
   Architecture: Tom Dyer (8 December 2026): "systempackager~installed('bash')",
   free space, and XTP through Network, all in newshell.
   Coding: Claude (Opus 5.5).

   pkg = .SystemPackager~new
   pkg~installed('bash')               1 or 0           rpm -q / dpkg-query
   pkg~version('bash')                 '' when absent
   pkg~check('qemu-kvm gcc make')~~table   one row per name
   pkg~install('qemu-kvm')             PROTECTED: dnf / apt-get, the policy decides
   pkg~remove('qemu-kvm')              PROTECTED

   st = .Storage~new
   st~free('/var')~~table              df -Pk: sizeMb, usedMb, freeMb, usePercent, mount
   st~freeMb('/var')                   the number only
   st~mounts~~table                    every real filesystem
   st~~table                           memoryMb, memoryFreeMb, swapMb, cpus, kvm

   x = .Network~new~xtp                (or .XtpGrid~new) the grid's XTP layer on an MU
   x~~table                            bridge, bridgeState, taps, attached, unitsActive
   x~taps~~table                       xtpNNNN: operstate, attached to the bridge
   x~units~~table                      rexxos-* services
   x~registrations('MU-ED209M')~~table node, state, source MAC, schema
   x~mi('MN1-ED209M')~~table           unit state, registered, heartbeat acks, crypto, MI-to-MI links (dev10)
   x~mis('MU-ED209M')~~table           every MI the MU has a unit or record for
   x~startUnit('rexxos-mi@MN1-ED209M') PROTECTED: systemctl start, the policy decides
   x~stopUnit('rexxos-mi@MN1-ED209M')  PROTECTED

   Programs run through oorexx_process, argv only, with a timeout. Names given
   to programs are checked against a strict pattern first. NEWSHELL_<PROGRAM>
   (NEWSHELL_RPM, NEWSHELL_DNF, NEWSHELL_DPKG_QUERY, NEWSHELL_APT_GET, NEWSHELL_DF,
   NEWSHELL_SYSTEMCTL, NEWSHELL_JOURNALCTL) names another program, for tests.
   dev9: an MI's journal is read for its running instance only (systemd InvocationID).
   Protected calls are logged through oorexx_logging (NewshellLog). */
::requires 'ShellObject.cls'
::requires 'ShellLog.cls'
::requires 'ShellPlatform.cls'
::requires 'ShellNative.cls'
::requires 'Process.cls'

/* ----------------------------------------------------------- packager -- */
::class SystemPackager public inherit ShellObject
::constant SHELL_HELP "pkg~installed(name) is 1 or 0; pkg~version(name) is '' when absent; pkg~check('a b c') gives a row per name; pkg~kind is rpm or deb (from /etc/os-release). pkg~install(name) and pkg~remove(name) are PROTECTED: the policy decides."

::method init
  expose osRelease distro like kind
  use strict arg osRelease = '/etc/os-release'
  distro = ''; like = ''
  do l over sysReadLines(osRelease)
    parse var l key '=' val
    val = val~strip('B', '"')~strip('B', "'")~lower
    if key == 'ID' then distro = val
    if key == 'ID_LIKE' then like = val
  end
  words = distro like
  kind = ''
  if wordpos('debian', words) > 0 | wordpos('ubuntu', words) > 0 then kind = 'deb'
  do w over .Array~of('rhel', 'fedora', 'centos', 'almalinux', 'rocky', 'ol')
    if wordpos(w, words) > 0 then kind = 'rpm'
  end
  do w over .Array~of('suse', 'opensuse', 'sles')
    if wordpos(w, words) > 0 then kind = 'rpm-zypper'
  end

::method distro
  expose distro
  return distro
::method kind
  expose kind
  return kind
::method manager
  expose kind
  select
    when kind == 'deb' then return 'apt-get'
    when kind == 'rpm' then return 'dnf'
    when kind == 'rpm-zypper' then return 'zypper'
    otherwise return ''
  end

::method installed
  use strict arg name
  return self~version(name) \== ''

::method version
  expose kind
  use strict arg name
  call checkPackageName name
  call notOnMi 'an MI has no package manager'   -- dev12
  if kind == 'deb' then do
    x = toolRun('dpkg-query', .Array~of('-W', '-f=${Status}|${Version}', name), 15000)
    if x == .nil then raise syntax 93.900 array ('dpkg-query is not available')
    if x~exitCode \= 0 then return ''
    parse value x~stdout~string with status '|' ver
    if status~word(3) \== 'installed' then return ''
    return ver~strip
  end
  if kind~left(3) == 'rpm' then do
    x = toolRun('rpm', .Array~of('-q', '--qf', '%{VERSION}-%{RELEASE}\n', name), 15000)
    if x == .nil then raise syntax 93.900 array ('rpm is not available')
    if x~exitCode \= 0 then return ''
    return x~stdout~string~makeArray('0a'x)[1]~strip
  end
  raise syntax 93.900 array ('no package manager known for distro' self~distro)

::method check
  use strict arg names
  rows = .Array~new
  do name over names~space~makeArray(' ')
    rows~append(.PackageRow~new(name, self~version(name)))
  end
  return .ShellCollection~new(rows)

::method install protected
  use strict arg name
  return self~change('install', name)

::method remove protected
  use strict arg name
  return self~change('remove', name)

::method change private
  expose kind
  use strict arg verb, name
  call notOnMi 'an MI has no package manager'   -- dev12
  call checkPackageName name
  select
    when kind == 'deb' then do
      prog = 'apt-get'
      argv = .Array~of('-y', '--no-install-recommends', verb, name)
      if verb == 'remove' then argv = .Array~of('-y', 'remove', name)
    end
    when kind == 'rpm' then do; prog = 'dnf'; argv = .Array~of('-y', verb, name); end
    when kind == 'rpm-zypper' then do; prog = 'zypper'; argv = .Array~of('--non-interactive', verb, name); end
    otherwise raise syntax 93.900 array ('no package manager known for distro' self~distro)
  end
  .NewshellLog~event('PACKAGE_'verb~upper 'start' name 'via' prog)
  x = toolRun(prog, argv, 900000)
  if x == .nil then raise syntax 93.900 array (prog 'is not available')
  .NewshellLog~event('PACKAGE_'verb~upper 'exit' x~exitCode name)
  if x~exitCode \= 0 then
    raise syntax 93.900 array (prog verb name 'failed, exit' x~exitCode':' lastLine(x~stderr~string))
  return .PackageRow~new(name, self~version(name))

::method identity
  return 'packager:'self~kind':'self~distro
::method fields
  return .Array~of('distro', 'kind', 'manager')

::class PackageRow public inherit ShellObject
::method init
  expose name version
  use strict arg name, version
::method name
  expose name
  return name
::method version
  expose version
  return version
::method installed
  expose version
  return version \== ''
::method identity
  expose name
  return 'package:'name
::method fields
  return .Array~of('name', 'installed', 'version')

/* ------------------------------------------------------------ storage -- */
::class Storage public inherit ShellObject
::constant SHELL_HELP "st~free(path) gives the filesystem holding path (sizeMb, usedMb, freeMb, usePercent, mount); st~freeMb(path) the number only; st~mounts every real filesystem. st~memoryMb, memoryFreeMb (MemAvailable), swapMb, cpus, kvm (1 when /dev/kvm exists). Read-only."

::method init
  expose procRoot kvmPath
  use strict arg procRoot = '/proc', kvmPath = '/dev/kvm'

::method free
  expose procRoot
  use strict arg path = '/'
  if path~verify(' ''"`$;&|<>()*?[]{}\', 'M') > 0 then raise syntax 93.900 array ('bad path' path)
  if .ShellPlatform~which('df') == '' then return mountRowFor(qualify(path), procRoot)   -- dev12: an MI
  rows = dfRows(.Array~of('-Pk', path))
  if rows~items = 0 then raise syntax 93.900 array ('df gave nothing for' path)
  return rows[rows~items]

::method freeMb
  use strict arg path = '/'
  return self~free(path)~freeMb

::method mounts
  expose procRoot
  if .ShellPlatform~which('df') == '' then return .ShellCollection~new(mountRows(procRoot))   -- dev12: an MI
  rows = .Array~new
  do r over dfRows(.Array~of('-Pk', '-x', 'tmpfs', '-x', 'devtmpfs', '-x', 'squashfs', '-x', 'overlay'))
    rows~append(r)
  end
  return .ShellCollection~new(rows)

::method meminfo private
  expose procRoot
  use strict arg key
  do l over sysReadLines(procRoot'/meminfo')
    parse var l k ':' v .
    if k == key then return v % 1024
  end
  return ''

::method memoryMb
  return self~meminfo('MemTotal')
::method memoryFreeMb
  return self~meminfo('MemAvailable')
::method swapMb
  return self~meminfo('SwapTotal')
::method cpus
  expose procRoot
  n = 0
  do l over sysReadLines(procRoot'/cpuinfo')
    if l~word(1) == 'processor' then n += 1
  end
  return n
::method kvm
  expose kvmPath
  return .File~new(kvmPath)~exists
::method identity
  return 'storage:'sysReadOne('/proc/sys/kernel/hostname')
::method fields
  return .Array~of('memoryMb', 'memoryFreeMb', 'swapMb', 'cpus', 'kvm')

::class StorageRow public inherit ShellObject
::method init
  expose filesystem sizeMb usedMb freeMb usePercent mount
  use strict arg filesystem, sizeMb, usedMb, freeMb, usePercent, mount
::method filesystem
  expose filesystem
  return filesystem
::method sizeMb
  expose sizeMb
  return sizeMb
::method usedMb
  expose usedMb
  return usedMb
::method freeMb
  expose freeMb
  return freeMb
::method usePercent
  expose usePercent
  return usePercent
::method mount
  expose mount
  return mount
::method identity
  expose mount filesystem
  return 'fs:'mount':'filesystem
::method fields
  return .Array~of('mount', 'filesystem', 'sizeMb', 'usedMb', 'freeMb', 'usePercent')

/* ----------------------------------------------------------- grid XTP -- */
/* The RexxOS grid's XTP layer on an MU (machine install candidate3): the
   bridge rexxos-xtp0, a TAP xtpNNNN per MI, the rexxos-mu-* and rexxos-mi@
   units, and the MU's registration records under /var/lib/rexxos-grid. */
::class XtpGrid public inherit ShellObject
::constant SHELL_HELP "x~bridge (rexxos-xtp0) and x~bridgeState; x~taps (xtpNNNN, attached or not); x~units (rexxos-* services); x~registrations(mu); x~mi(name): unit, registered, heartbeatAcks, cryptoProvider; x~mis(mu); x~jobs(mu) (job counts, G5.3) and x~job(mu, id). x~startUnit(unit) and x~stopUnit(unit) are PROTECTED: the policy decides."

::method init
  expose sysNet gridRoot bridgeName
  use strict arg sysNet = '/sys/class/net', gridRoot = '/var/lib/rexxos-grid', bridgeName = 'rexxos-xtp0'

::method bridge
  expose bridgeName
  return bridgeName
::method bridgeState
  expose sysNet bridgeName
  if \.File~new(sysNet'/'bridgeName)~exists then return 'absent'
  v = sysReadOne(sysNet'/'bridgeName'/operstate')
  if v == .nil then return 'unknown'
  return v

::method taps
  expose sysNet bridgeName
  rows = .Array~new
  attached = .File~new(sysNet'/'bridgeName'/brif')~list
  if attached == .nil then attached = .Array~new
  list = .File~new(sysNet)~list
  if list == .nil then return .ShellCollection~new(rows)
  do name over list~sortWith(.CaselessComparator~new)
    if name~left(3) \== 'xtp' | \name~substr(4)~dataType('W') then iterate
    state = sysReadOne(sysNet'/'name'/operstate'); if state == .nil then state = 'unknown'
    rows~append(.XtpTap~new(name, state, attached~hasItem(name)))
  end
  return .ShellCollection~new(rows)

::method tapCount
  return self~taps~items~items
::method attachedCount
  n = 0
  do t over self~taps; if t~attached then n += 1; end
  return n

::method units
  rows = .Array~new
  x = toolRun('systemctl', .Array~of('list-units', '--all', '--plain', '--no-legend', '--no-pager', '--type=service', 'rexxos-*'), 15000)
  if x == .nil then return .ShellCollection~new(rows)
  do l over x~stdout~string~makeArray('0a'x)
    parse var l unit load active sub description
    if unit~left(7) \== 'rexxos-' then iterate
    rows~append(.GridUnit~new(unit, load, active, sub, description~strip))
  end
  return .ShellCollection~new(rows)

::method unitsActive
  n = 0
  do u over self~units; if u~active == 'active' then n += 1; end
  return n

::method unitState
  use strict arg unit
  call checkUnitName unit
  x = toolRun('systemctl', .Array~of('is-active', unit'.service'), 15000)
  if x == .nil then return 'unknown'
  return x~stdout~string~changeStr('0d'x, '')~changeStr('0a'x, '')~strip   -- strip alone leaves the line end

::method registrations
  expose gridRoot
  use strict arg mu
  call checkNodeName mu
  rows = .Array~new
  dir = gridRoot'/'mu'/registrations'
  list = .File~new(dir)~list
  if list == .nil then return .ShellCollection~new(rows)
  do name over list~sortWith(.CaselessComparator~new)
    if name~right(5) \== '.json' then iterate
    rows~append(.XtpRegistration~fromFile(dir'/'name))
  end
  return .ShellCollection~new(rows)

::method heartbeatAcks
  use strict arg mi
  return self~miJournalCount(mi, 'HEARTBEAT-ACK')

::method miJournalCount private
  use strict arg mi, needle
  n = 0
  do l over self~miJournal(mi)
    if l~pos(needle) > 0 then n += 1
  end
  return n

::method cryptoProvider
  use strict arg mi
  text = self~miJournal(mi)~makeString('L', '0a'x)
  key = '"crypto_provider":"'
  p = text~lastPos(key)
  if p = 0 then return ''
  parse value text~substr(p + key~length) with val '"'
  return val

/* dev10 (8 Dec 2026, standing rule R11: MI to MI on one machine is Level 2): the MI's own mesh probe result,
   from the last "GRID NODE LINKS source=MI up=U total=T" line of its running instance, as 'U/T'
   ('' when it has not probed yet). */
::method links
  use strict arg mi
  last = ''
  do l over self~miJournal(mi)
    if l~pos('GRID NODE LINKS') > 0 then last = l
  end
  if last == '' then return ''
  parse var last . 'up=' up . 'total=' total .
  return up'/'total

/* dev9 (8 Dec 2026, G5.1e on ED209M): the lines of the MI's *running* instance only, by its systemd
   InvocationID.  Before, the whole unit journal was read: after 536 restarts it passed the 1 MB output cap,
   the cap kept the oldest lines, and the newest heartbeat acks were cut off, so the count was 0.
   A read that is cut off or timed out now raises instead of answering 0. */
::method miJournal
  use strict arg mi
  call checkNodeName mi
  unit = 'rexxos-mi@'mi'.service'
  inv = ''
  s = toolRun('systemctl', .Array~of('show', '-p', 'InvocationID', '--value', unit), 15000)
  if s \== .nil then inv = s~stdout~string~changeStr('0d'x, '')~changeStr('0a'x, '')~strip
  if inv~verify('0123456789abcdef') > 0 then inv = ''
  if inv \== '' then args = .Array~of('_SYSTEMD_INVOCATION_ID='inv, '-o', 'cat', '--no-pager')
  else args = .Array~of('-u', unit, '-o', 'cat', '--no-pager', '-n', '2000')
  x = toolRun('journalctl', args, 30000)
  if x == .nil then return .Array~new
  if x~timedOut then raise syntax 93.900 array ('journalctl for' unit 'timed out')
  if x~outputTruncated then raise syntax 93.900 array ('journalctl for' unit 'gave more than the output cap')
  return x~stdout~string~makeArray('0a'x)

::method mi
  expose gridRoot
  use strict arg mi, mu = ''
  call checkNodeName mi
  if mu == '' then mu = 'MU-'mi~substr(mi~pos('-') + 1)
  registered = .File~new(gridRoot'/'mu'/registrations/'mi'.json')~exists
  return .XtpMi~new(mi, mu, self~unitState('rexxos-mi@'mi), registered, self~heartbeatAcks(mi), self~cryptoProvider(mi), self~links(mi))

::method mis
  use strict arg mu
  call checkNodeName mu
  names = .Array~new
  do r over self~registrations(mu); if \names~hasItem(r~node) then names~append(r~node); end
  do u over self~units
    if u~unit~left(10) == 'rexxos-mi@' then do
      parse value u~unit with 'rexxos-mi@' n '.service'
      if \names~hasItem(n) then names~append(n)
    end
  end
  rows = .Array~new
  do n over names~sortWith(.CaselessComparator~new); rows~append(self~mi(n, mu)); end
  return .ShellCollection~new(rows)

/* dev11 (G5.3, Claude (Opus 5.5)): the MU's job store (GRID_ROOT/jobs, written by the grid kit's GridJobStore).
   jobs(mu): a Directory of counts PENDING LEASED DONE FAILED LATE, and READABLE (.false when this user cannot
   read the store: it is root only).  job(mu, id): an XtpJob row, read from the store's record files. */
::method jobs
  expose gridRoot
  use strict arg mu
  call checkNodeName mu
  d = .Directory~new
  base = gridRoot'/'mu'/jobs'
  d['READABLE'] = (.File~new(base'/done')~list \== .nil)
  do st over .Array~of('pending', 'leased', 'done', 'failed', 'late')
    n = 0
    list = .File~new(base'/'st)~list
    if list \== .nil then do f over list
      if st == 'late' then do; if f~right(7) == '.result' then n += 1; end
      else if f~right(4) == '.job' then n += 1
    end
    d[st~upper] = n
  end
  return d

::method job
  expose gridRoot
  use strict arg mu, id
  call checkNodeName mu
  if id == '' | id~length > 64 | verify(id, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-') > 0 then
    raise syntax 93.900 array ('not a job id:' id)
  base = gridRoot'/'mu'/jobs'
  if .File~new(base'/done/'id'.result')~exists then do
    r = jobRecord(base'/done/'id'.result')
    c = jobRecord(base'/done/'id'.receipt')
    receipt = ''; if c~items >= 4 then receipt = c[4]
    if r~items >= 9 then return .XtpJob~new(id, 'DONE', r[3], r[4], r[5], r[9], receipt)
  end
  if .File~new(base'/leased/'id'.lease')~exists then do
    parse value sysReadOne(base'/leased/'id'.lease') with node '|' . '|' . '|' attempt
    return .XtpJob~new(id, 'LEASED', node, '', '', attempt, '')
  end
  if .File~new(base'/pending/'id'.job')~exists then return .XtpJob~new(id, 'PENDING', '', '', '', '', '')
  if .File~new(base'/failed/'id'.job')~exists then return .XtpJob~new(id, 'FAILED', '', '', '', '', '')
  return .XtpJob~new(id, 'UNKNOWN', '', '', '', '', '')

::method startUnit protected
  use strict arg unit
  return self~unitChange('start', unit)

::method stopUnit protected
  use strict arg unit
  return self~unitChange('stop', unit)

::method unitChange private
  use strict arg verb, unit
  call checkUnitName unit
  .NewshellLog~event('GRID_UNIT_'verb~upper 'start' unit)
  x = toolRun('systemctl', .Array~of(verb, unit'.service'), 120000)
  if x == .nil then raise syntax 93.900 array ('systemctl is not available')
  .NewshellLog~event('GRID_UNIT_'verb~upper 'exit' x~exitCode unit)
  if x~exitCode \= 0 then raise syntax 93.900 array ('systemctl' verb unit 'failed, exit' x~exitCode':' lastLine(x~stderr~string))
  return self~unitState(unit)

::method identity
  expose bridgeName
  return 'xtpgrid:'sysReadOne('/proc/sys/kernel/hostname')':'bridgeName
::method fields
  return .Array~of('bridge', 'bridgeState', 'tapCount', 'attachedCount', 'unitsActive')

::class XtpTap public inherit ShellObject
::method init
  expose name operstate attached
  use strict arg name, operstate, attached
::method name
  expose name
  return name
::method operstate
  expose operstate
  return operstate
::method attached
  expose attached
  return attached
::method identity
  expose name
  return 'tap:'name
::method fields
  return .Array~of('name', 'operstate', 'attached')

::class XtpRegistration public inherit ShellObject
::method fromFile class
  use strict arg path
  text = ''
  do l over sysReadLines(path); text = text || l; end
  signal on syntax name bad
  j = .JSON~fromJSON(text)
  obs = j['mu_observation']
  mac = ''
  if obs \== .nil then mac = obs['observed_source']
  return self~new(j['node_id'], j['mu_id'], j['state'], mac, j['schema'], path)
bad:
  return self~new(filespec('name', path)~changeStr('.json', ''), '', 'UNREADABLE', '', '', path)

::method init
  expose node mu state mac schema path
  use strict arg node, mu, state, mac, schema, path
  if node == .nil then node = ''
  if mu == .nil then mu = ''
  if state == .nil then state = ''
  if mac == .nil then mac = ''
  if schema == .nil then schema = ''
::method node
  expose node
  return node
::method mu
  expose mu
  return mu
::method state
  expose state
  return state
::method mac
  expose mac
  return mac
::method schema
  expose schema
  return schema
::method path
  expose path
  return path
::method identity
  expose node mu
  return 'registration:'mu':'node
::method fields
  return .Array~of('node', 'mu', 'state', 'mac', 'schema')

::class XtpJob public inherit ShellObject
::method init
  expose id state node rc timedOut attempt receipt
  use strict arg id, state, node, rc, timedOut, attempt, receipt
::method id
  expose id; return id
::method state
  expose state; return state
::method node
  expose node; return node
::method rc
  expose rc; return rc
::method timedOut
  expose timedOut; return timedOut == '1'
::method attempt
  expose attempt; return attempt
::method receipt
  expose receipt; return receipt
::method identity
  expose id; return 'job' id
::method fields
  return .Array~of('id', 'state', 'node', 'rc', 'timedOut', 'attempt', 'receipt')

/* a GridJobStore record file (TAG|hex|hex...) as an Array: [1] the tag, then each field decoded */
::routine jobRecord
  use strict arg path
  row = .Array~new
  text = sysReadOne(path)
  if text == .nil then return row
  parts = text~makeArray('|')
  if parts~items = 0 then return row
  row~append(parts[1])
  do i = 2 to parts~items
    signal on syntax name bad
    row~append(x2c(parts[i]))
    signal off syntax
  end
  return row
bad:
  return .Array~new

::class XtpMi public inherit ShellObject
::method init
  expose name mu unit registered heartbeatAcks cryptoProvider links
  use strict arg name, mu, unit, registered, heartbeatAcks, cryptoProvider, links = ''
::method name
  expose name
  return name
::method mu
  expose mu
  return mu
::method unit
  expose unit
  return unit
::method registered
  expose registered
  return registered
::method heartbeatAcks
  expose heartbeatAcks
  return heartbeatAcks
::method cryptoProvider
  expose cryptoProvider
  return cryptoProvider
::method links
  expose links
  return links
/* dev10: every peer the MI probes must be up (R11); an MI that has not probed yet, or has no peers, passes */
::method linksUp
  expose links
  if links == '' then return .true
  parse var links up '/' total
  return up == total
::method healthy
  expose unit registered heartbeatAcks
  return unit == 'active' & registered & heartbeatAcks > 0 & self~linksUp
::method identity
  expose name
  return 'mi:'name
::method fields
  return .Array~of('name', 'mu', 'unit', 'registered', 'heartbeatAcks', 'cryptoProvider', 'links', 'healthy')

::class GridUnit public inherit ShellObject
::method init
  expose unit load active sub description
  use strict arg unit, load, active, sub, description
::method unit
  expose unit
  return unit
::method load
  expose load
  return load
::method active
  expose active
  return active
::method sub
  expose sub
  return sub
::method description
  expose description
  return description
::method identity
  expose unit
  return 'unit:'unit
::method fields
  return .Array~of('unit', 'load', 'active', 'sub', 'description')

/* ----------------------------------------------------------- routines -- */
/* Own copies of ShellNet's readers, so ShellNet can require this package. */
::routine sysReadLines
  use strict arg path
  list = .Array~new
  s = .Stream~new(path)
  if s~open('READ') \= 'READY:' then return list
  do forever
    l = s~lineIn
    if l == '', s~state \== 'READY' then leave
    list~append(l)
  end
  s~close
  return list

::routine sysReadOne
  use strict arg path
  s = .Stream~new(path)
  if s~open('READ') \= 'READY:' then return .nil
  v = s~lineIn
  s~close
  return v

::routine sysWhich                        -- dev12: '' on an MI (ShellPlatform)
  use strict arg name
  return .ShellPlatform~which(name)

/* A program by name, or the one NEWSHELL_<NAME> names; .nil when it cannot run */
::routine toolRun public
  use strict arg name, args, timeoutMs
  envName = 'NEWSHELL_'name~upper~changeStr('-', '_')
  prog = value(envName,, 'ENVIRONMENT')
  if prog == '' then prog = sysWhich(name)
  if prog == '' then return .nil
  argv = .Array~of(prog)
  do a over args; argv~append(a); end
  spec = .ProcessSpec~new(argv)
  spec~timeoutMs = timeoutMs
  x = .ShellPlatform~run(spec, name)
  if x~failedToStart then return .nil
  return x

::routine dfRows
  use strict arg args
  rows = .Array~new
  x = toolRun('df', args, 15000)
  if x == .nil then return rows
  lines = x~stdout~string~makeArray('0a'x)
  do i = 2 to lines~items
    parse value lines[i] with fsys size used avail pct mount
    if fsys == '' | \size~dataType('W') then iterate
    rows~append(.StorageRow~new(fsys, size % 1024, used % 1024, avail % 1024, pct~changeStr('%', ''), mount~strip))
  end
  return rows

/* dev12: storage without df (an MI): the mounts from PROC/self/mountinfo, sizes by
   statvfs through the native providers (.ShellNative~capacity, ChatGPT). Pseudo file
   systems are left out, as df -x leaves them out. usedMb is sizeMb - freeMb, where
   freeMb is what an unprivileged writer may use (f_bavail); df's used counts f_bfree,
   so the two can differ by the reserved blocks. Without the providers the sizes are ''. */
::routine mountRows public
  use strict arg procRoot = '/proc'
  rows = .Array~new
  skip = 'proc sysfs devpts cgroup cgroup2 mqueue debugfs tracefs securityfs pstore bpf configfs' -
         'fusectl hugetlbfs autofs binfmt_misc tmpfs devtmpfs squashfs overlay nsfs rpc_pipefs' -
         'selinuxfs efivarfs ramfs'
  seen = .Set~new
  do l over sysReadLines(procRoot'/self/mountinfo')
    parse var l . . . . mnt . ' - ' fstype source .
    if fstype == '' | wordpos(fstype, skip) > 0 then iterate
    mnt = unoctal(mnt)
    if seen~hasIndex(mnt) then iterate
    seen~put(mnt)
    rows~append(storageRowOf(source, mnt))
  end
  return rows

::routine mountRowFor public
  use strict arg path, procRoot = '/proc'
  best = ''; src = ''
  do l over sysReadLines(procRoot'/self/mountinfo')
    parse var l . . . . mnt . ' - ' fstype source .
    mnt = unoctal(mnt)
    if mnt \== '/', path \== mnt, path~left(mnt~length + 1) \== mnt'/' then iterate
    if mnt~length >= best~length then do; best = mnt; src = source; end
  end
  if best == '' then raise syntax 93.900 array ('no mount holds' path)
  return storageRowOf(src, best, path)

::routine storageRowOf
  use strict arg source, mnt, path = (mnt)
  c = .ShellNative~capacity(path)
  if c == .nil then return .StorageRow~new(source, '', '', '', '', mnt)
  numeric digits 30
  size = c['total'] % 1048576; free = c['free'] % 1048576
  pct = ''
  if size > 0 then pct = ((size - free) * 100 + size - 1) % size
  return .StorageRow~new(source, size, size - free, free, pct, mnt)

::routine unoctal                          -- mountinfo writes space, tab, newline and \ as \ooo
  use strict arg s
  out = .MutableBuffer~new
  i = 1
  do while i <= s~length
    c = s~subchar(i)
    o = s~substr(i + 1, 3)
    if c == '\', o~verify('01234567') = 0, o~length = 3 then do
      out~append(d2c(o~substr(1, 1) * 64 + o~substr(2, 1) * 8 + o~substr(3, 1)))
      i += 4
    end
    else do; out~append(c); i += 1; end
  end
  return out~string

::routine notOnMi public                  -- dev12: a host-only action, refused on an MI with the reason
  use strict arg why
  if .ShellPlatform~onMi then raise syntax 93.900 array ('MI profile:' why)
  return

::routine lastLine
  use strict arg text
  lines = text~strip('T', '0a'x)~makeArray('0a'x)
  if lines~items = 0 then return ''
  return lines[lines~items]~strip~left(160)

::routine checkPackageName public
  use strict arg name
  if name == '' | name~left(1)~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') > 0 | -
     name~verify('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789+._-') > 0 | name~length > 128 then
    raise syntax 93.900 array ('bad package name:' name~left(60))
  return name

::routine checkNodeName public
  use strict arg name
  if name == '' | name~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-') > 0 | name~length > 64 then
    raise syntax 93.900 array ('bad grid name (upper case, digits, -):' name~left(60))
  return name

::routine checkUnitName public
  use strict arg unit
  ok = .Array~of('rexxos-mu-l2', 'rexxos-mu-queue', 'rexxos-mu-forwarder')~hasItem(unit)
  if \ok, unit~left(10) == 'rexxos-mi@' then do
    n = unit~substr(11)
    ok = n \== '' & n~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-') = 0
  end
  if \ok then raise syntax 93.900 array ('not a grid unit:' unit~left(60))
  return unit
