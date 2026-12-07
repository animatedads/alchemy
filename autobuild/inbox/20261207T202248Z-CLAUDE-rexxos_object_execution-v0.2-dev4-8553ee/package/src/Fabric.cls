/* RexxOS Object Execution v0.2-dev1 -- local fabric, storage reader, lease, digest
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
   LOCAL PROOF: the filesystem stands in for Queue Fabric (inbox), Storage Fabric
   (checkpoints) and the lease/ownership records. No ED209 or XTP code is used. */

::class LocalFabric public

::method init
  expose root seq
  use strict arg root
  seq = 0

::method root
  expose root
  return root

::method now                      -- microseconds since year 1: a 17-digit number
  return time('F')

::method since                    -- microseconds elapsed since a ~now value.
  use strict arg t                -- 20 digits: at Rexx's default 9 digits every
  numeric digits 20               -- difference of two ~now values rounds to 0 or 1E+8
  return time('F') - t

::method exists
  use strict arg path
  return SysFileExists(path)

::method read                     -- first line or .nil
  use strict arg path
  if \SysFileExists(path) then return .nil
  s = .stream~new(path)
  if s~open('READ') \= 'READY:' then return .nil
  line = s~linein
  s~close
  return line

::method readLines                -- array or .nil
  use strict arg path
  if \SysFileExists(path) then return .nil
  s = .stream~new(path)
  if s~open('READ') \= 'READY:' then return .nil
  a = s~arrayin
  s~close
  return a

::method publish                  -- atomic single line
  use strict arg path, line
  self~publishLines(path, .array~of(line))

::method publishLines             -- atomic: write tmp then rename
  use strict arg path, lines
  tmp = path'.tmp'
  s = .stream~new(tmp)
  if s~open('WRITE REPLACE') \= 'READY:' then raise syntax 93.900 array('open failed:' tmp)
  do line over lines
    s~lineout(line)
  end
  s~close
  rc = SysFileMove(tmp, path)
  if rc \= 0 then do              -- target exists: only non-fencing records are replaced
    call SysFileDelete path
    rc = SysFileMove(tmp, path)
  end
  if rc \= 0 then raise syntax 93.900 array('publish failed:' path rc)

::method remove
  use strict arg path
  call SysFileDelete path

/* ---- Queue Fabric stand-in: per-node inbox, one file per message ---- */
::method send
  expose root seq
  use strict arg toNode, fromNode, header, lines=(.array~new)
  dir = root'/inbox.'toNode
  if \SysIsFileDirectory(dir) then call SysMkDir dir
  seq = seq + 1
  name = right(time('F'),20,'0')'.'fromNode'.'seq'.msg'
  all = .array~of(header)
  do l over lines
    all~append(l)
  end
  self~publishLines(dir'/'name, all)

::method receive                  -- array of messages (each an array of lines), oldest first
  expose root
  use strict arg node
  out = .array~new
  dir = root'/inbox.'node
  if \SysIsFileDirectory(dir) then return out
  call SysFileTree dir'/*.msg', f., 'FO'
  if f.0 = 0 then return out
  names = .array~new
  do i = 1 to f.0
    names~append(f.i)
  end
  names = names~sort
  do p over names
    m = self~readLines(p)
    call SysFileDelete p
    if m \== .nil then if m~items > 0 then out~append(m)
  end
  return out

/* ---- process identity and lease ---- */
::method processIdentity
  use strict arg pid
  line = self~read('/proc/'pid'/stat')
  if line == .nil then return .nil
  tail = substr(line, lastpos(')', line) + 2)
  if word(tail, 1) = 'Z' then return .nil
  return word(tail, 20)

::method alive                    -- process exists (says nothing about progress)
  use strict arg pid, identity
  return self~processIdentity(pid) == identity

::method heartbeat
  expose root
  use strict arg node
  self~publish(root'/hb.'node, time('F'))

::method beatAge                  -- microseconds since last heartbeat, or .nil
  expose root
  use strict arg node
  t = self~read(root'/hb.'node)
  if t == .nil then return .nil
  return self~since(t)

/* ---- fencing records are append-only, never overwritten ----
   own.<P>.<epoch>      = "node epoch resume"   current owner = highest epoch
   task.<P>.<r>.<gen>   = "node gen"            current grant = highest gen  */
::method highest                  -- highest numeric suffix of files prefix.*
  expose root
  use strict arg prefix
  call SysFileTree root'/'prefix'.*', f., 'FO'
  best = -1
  do i = 1 to f.0
    sfx = substr(f.i, lastpos('.', f.i) + 1)
    if datatype(sfx, 'W') then best = max(best, sfx)
  end
  return best

::method owner
  expose root
  use strict arg block
  e = self~highest('own.'block)
  if e < 0 then return .nil
  parse value self~read(root'/own.'block'.'e) with node epoch resume
  return .array~of(node, epoch, resume)

::method publishOwner
  expose root
  use strict arg block, node, epoch, resume
  self~publish(root'/own.'block'.'epoch, node epoch resume)

::method taskGrant                -- (node gen) or (.nil 0)
  expose root
  use strict arg block, round
  g = self~highest('task.'block'.'round)
  if g < 0 then return .array~of('', 0)
  parse value self~read(root'/task.'block'.'round'.'g) with node gen
  return .array~of(node, gen)

::method publishTask
  expose root
  use strict arg block, round, node, gen
  self~publish(root'/task.'block'.'round'.'gen, node gen)

/* ---- Storage Fabric stand-in: blk.<P>.<epoch>.<step> ----
   Reader rule (epoch fence): with owner (node, curEpoch, resumeAt), a checkpoint
   written at epoch e is valid only if e = curEpoch, or e < curEpoch and its
   step <= resumeAt. (Rexx names are case-blind: never call them E and e.) A writer that was
   fenced at epoch e can never extend history past the resume point r.        */
::method checkpointPath
  expose root
  use strict arg block, epoch, step
  return root'/blk.'block'.'epoch'.'step

::method validCheckpoints         -- array of (step, epoch) valid under the reader rule
  expose root
  use strict arg block
  own = self~owner(block)
  out = .array~new
  if own == .nil then return out
  curEpoch = own[2]; resumeAt = own[3]
  call SysFileTree root'/blk.'block'.*', f., 'FO'
  do i = 1 to f.0
    name = filespec('name', f.i)
    if right(name, 4) = '.tmp' then iterate
    parse var name 'blk.' (block) '.' e '.' s
    if \datatype(e, 'W') | \datatype(s, 'W') then iterate
    if e = curEpoch | (e < curEpoch & s <= resumeAt) then out~append(.array~of(s, e))
  end
  return out

::method latestStep               -- highest valid committed step, -1 if none
  use strict arg block
  best = -1
  do c over self~validCheckpoints(block)
    if c[1] > best then best = c[1]
  end
  return best

::method loadCheckpoint           -- values array for a step, validated, or .nil
  use strict arg block, step
  chosen = .nil
  do c over self~validCheckpoints(block)
    if c[1] = step then
      if chosen == .nil then chosen = c
      else if c[2] > chosen[2] then chosen = c
  end
  if chosen == .nil then return .nil
  lines = self~readLines(self~checkpointPath(block, chosen[2], step))
  if lines == .nil then return .nil
  parse value lines[1] with 'BLOCK' b first count e s
  if lines~items \= count + 2 then raise syntax 93.900 array('checkpoint truncated' block step)
  values = .array~new(count)
  do k = 1 to count
    values[k] = lines[k + 1]
  end
  parse value lines[count + 2] with 'SUM' sum
  if sum \= .Digest~of(first, values) then raise syntax 93.900 array('checkpoint digest mismatch' block step)
  return values

::method writeCheckpoint
  use strict arg block, first, epoch, step, values
  lines = .array~of('BLOCK' block first values~items epoch step)
  do v over values
    lines~append(v)
  end
  lines~append('SUM' .Digest~of(first, values))
  self~publishLines(self~checkpointPath(block, epoch, step), lines)

::class Digest public
::method of class                 -- order-sensitive digest of a value range
  use strict arg first, values
  numeric digits 20
  sum = 0
  do k = 1 to values~items
    sum = (sum + (first + k - 1) * values[k] + k) // 999999937
  end
  return sum
