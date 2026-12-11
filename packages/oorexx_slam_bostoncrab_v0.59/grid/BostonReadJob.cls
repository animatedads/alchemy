/* BostonReadJob.cls - Boston Crab as a job on the grid (v0.54).            */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/*                                                                          */
/* The class the grid emulator hands an MI (rexxos_grid_emulator v0.1-dev2: */
/* init(data, rows), steps, zero, add, compute(k), report(total)). Its data */
/* is made by grid/make_story_data.rex and holds no story text and no      */
/* paths (v0.52): only Storage Fabric pins, an object id and its SHA-256.   */
/* From v0.54 each story is one row with all it needs, because the grid     */
/* splits a job's data among its parts by rows (v0.52's shared header went  */
/* to part 1 only):                                                         */
/*   ##BOSTON-STORY## name generation=G store=NODE role=objectId@sha256:hex */
/*   ... for each role: the five vocabulary files, story and cast           */
/* A step binds each of its stories' inputs (the vocabulary and the story) */
/* on the node as one sealed StorageRefSet through a StorageJobBinding      */
/* (grid/BostonStorage.cls): the bytes come from the store by Storage       */
/* Fabric's peer protocol and are published into the binding's folder only */
/* when they hash to their pins. The Reader then reads that folder exactly */
/* as read_story reads a story's folder, so the reading id ("name=id") is  */
/* the one read_story gives, and "the job noticed nothing" after a         */
/* failover is one comparison of strings. A pin the store cannot serve, or */
/* bytes that do not match it, stop the step: nothing unverified is read.  */
/*                                                                          */
/* The job's own methods open no files and run no commands (the MI's       */
/* security manager covers this class); the Storage Fabric, an installed   */
/* package, does the moving under leases.                                  */
::class BostonReadJob public
::method module_version class
  return "0.54"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.54"
::method module_lastChanged
  return "2026-12-10"
::attribute evidence get
::method init
  expose stories rows evidence
  use strict arg data, rows
  stories = .Array~new
  evidence = .Array~new
  do ln over data~makeArray('0a'x)
    ln = ln~strip('T', '0d'x)
    if ln~word(1) \== '##BOSTON-STORY##' then iterate
    s = .Directory~new
    s['name'] = ln~word(2)
    s['generation'] = ''
    s['store'] = ''
    s['pins'] = .Array~new
    do w over ln~subWords(3)
      parse var w key '=' val
      select
        when key == 'generation' then s['generation'] = val
        when key == 'store' then s['store'] = val
        otherwise do
          parse var val oid '@' digest
          s['pins']~append(.Array~of(key, oid, digest))
        end
      end
    end
    if s['generation'] == '' | s['store'] == '' | s['pins']~items = 0 then raise syntax 88.900 array('BostonReadJob: story' s['name'] 'has no generation, store or pins')
    do p over s['pins']
      p[2] = .StoragePinnedRef~new(.StorageRef~new(p[2], p[3]), s['generation'], p[3])
    end
    stories~append(s)
  end
::method steps
  expose stories rows
  return (stories~items + rows - 1) % rows
::method zero
  return ''
/* the name of the first story in the data */
::method firstStory
  expose stories
  return stories[1]['name']
/* a set of "name=id" words: the union, sorted, so the order in which parts
   are combined does not matter */
::method add
  use strict arg a, b
  t = .Array~new
  do w over (a b)~subWords
    t~append(w)
  end
  out = ''
  prev = ''
  do w over t~sort
    if w == prev then iterate
    out = out w
    prev = w
  end
  return out~strip
::method compute
  expose stories rows evidence
  use strict arg k
  authorities = .Directory~new
  binding = .nil
  out = ''
  do i = (k - 1) * rows + 1 to min(k * rows, stories~items)
    s = stories[i]
    authority = authorities[s['store']]
    if authority == .nil then do
      authority = .BostonFabricAuthority~new(.StoragePeerClient~new(.BostonFabric~nodeId, .BostonFabric~reach(s['store'])), s['store'])
      authorities[s['store']] = authority
    end
    set = .StorageRefSet~new('boston-crab/'s['name'], s['generation'])
    do p over s['pins']
      set~add(p[1], p[2])
    end
    binding = .StorageJobBinding~new('boston-'s['name']'-step'k, .BostonFabric~nodeId, set~seal)
    signal on syntax name failed
    binding~bind(authority)
    folder = authority~folder(binding~jobId)
    rd = .Reader~new(folder)
    rd~readFile(binding~localPath('story'))
    r = .BostonReading~new(rd, .nil, s['name'])
    signal off syntax
    authority~discard(binding)
    out = out s['name']'='r~id
  end
  do a over authorities~allItems
    do e over a~evidence
      evidence~append(e)
    end
    a~close
  end
  return out~strip
failed:
  if binding \== .nil then authority~discard(binding)
  do a over authorities~allItems
    a~close
  end
  raise propagate
/* each story and the first 16 hex digits of its reading id */
::method report
  use strict arg v
  out = ''
  do w over v~subWords
    parse var w nm '=sha256:' hex
    out = out nm'='hex~left(16)
  end
  return 'readings='v~words out
::requires 'reading.cls'
::requires 'BostonStorage.cls'
