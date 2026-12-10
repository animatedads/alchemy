/* BostonReadJob.cls - Boston Crab as a job on the grid (v0.51).            */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/*                                                                          */
/* The class the grid emulator hands an MI (rexxos_grid_emulator v0.1-dev2: */
/* init(data, rows), steps, zero, add, compute(k), report(total)). Its data */
/* is a story file made by grid/make_story_data.rex: stories, each          */
/* "##BOSTON-STORY## name", then an optional "##CAST## a|b|c" line, then  */
/* the story's lines. A step reads `rows` stories and gives "name=id" for   */
/* each, the reading's id (sha256 over the build and the inputs). The same  */
/* story read from its folder by read_story.rex has the same id, so "the    */
/* job noticed nothing" after a failover is one comparison of strings.      */
/*                                                                          */
/* It opens no files and runs no commands: the MI's security manager covers */
/* this class. The Reader, a library like any installed package, loads the  */
/* compiled vocabulary from the folder on REXX_PATH that holds              */
/* concepts.words (.Reader~home).                                           */
::class BostonReadJob public
::method module_version class
  return "0.51"
::method module_lastChanged class
  return "2026-12-10"
::method module_version
  return "0.51"
::method module_lastChanged
  return "2026-12-10"
::method init
  expose stories rows
  use strict arg data, rows
  stories = .Array~new
  cur = .nil
  do ln over data~makeArray('0a'x)
    ln = ln~strip('T', '0d'x)
    if ln~word(1) == '##BOSTON-STORY##' then do
      cur = .Directory~new
      cur['name'] = ln~word(2)
      cur['cast'] = .nil
      cur['lines'] = .Array~new
      stories~append(cur)
      iterate
    end
    if cur == .nil then iterate
    if ln~word(1) == '##CAST##' then do
      cur['cast'] = ln~substr(ln~pos('##CAST##') + 9)~makeArray('|')
      iterate
    end
    cur['lines']~append(ln)
  end
::method steps
  expose stories rows
  return (stories~items + rows - 1) % rows
::method zero
  return ''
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
  expose stories rows
  use strict arg k
  out = ''
  home = .Reader~home
  do i = (k - 1) * rows + 1 to min(k * rows, stories~items)
    s = stories[i]
    rd = .Reader~new(home)
    rd~readText(s['lines'], s['cast'])
    r = .BostonReading~new(rd, .nil, s['name'])
    out = out s['name']'='r~id
  end
  return out~strip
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
