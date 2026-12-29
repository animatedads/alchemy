/* TextExtender.cls - text search beside a table, after DB2 Text Extender (v0.1-dev4).                        */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.                                             */
/* Clean room: what it does follows IBM's manual (Text Extender Administration and Programming, SH12-6720);   */
/* the code, the messages and the file formats are our own.                                                   */
/*                                                                                                            */
/*   tx = .TextExtender~new                                                                                   */
/*   tx~enableDatabase                                   SQL knows CONTAINS, RANK, NO_OF_MATCHES ...          */
/*   tx~enableTextColumn(sql, 'SAMPLE', 'COMMENT')       its texts are read and indexed                       */
/*   sql~execute("SELECT DATE FROM SAMPLE WHERE CONTAINS(COMMENT, '""compress""') = 1")                       */
/*   tx~updateIndex('SAMPLE', 'COMMENT')                 new rows count in the rank from here                 */
/* A row that is newer than the last update is found all the same: see TextIndex~holding.                     */

::class TextExtender public subclass TextPart
::constant FUNCTIONS 'CONTAINS NO_OF_MATCHES RANK REFINE HIGHLIGHT'
::attribute language get
::method init
  expose language columns arguments thesauri said
  use strict arg folder = (self~class~dictionary)
  language = .TextLanguage~new(folder)
  columns = .Directory~new
  arguments = .StringTable~new
  thesauri = .Directory~new
  said = .nil
/* the dictionary of this package: beside its src folder */
::method dictionary class
  file = .context~package~name
  return file~left(file~lastPos('/') - 1)'/../dict/en'

/* ------------------------------------------------------------------ preparing */
/* SQL in this process knows the functions. The registry is NoSQLServer's (v0.94); it is found by name, so    */
/* this package runs without a database too.                                                                  */
::method enableDatabase
  use strict arg registry = (.context~package~findClass('SQLFunctionRegistry'))
  if registry == .nil then .TextPart~refuse('text extender: this NoSQLServer has no SQLFunctionRegistry; v0.94 or later is needed')
  do f over self~functions~subWords
    high = 2
    if f == 'HIGHLIGHT' then high = 4
    registry~register(f, self, 2, high)
    registry~register('DB2TX.'f, self, 2, high)
  end
  return self
::method disableDatabase
  use strict arg registry = (.context~package~findClass('SQLFunctionRegistry'))
  if registry == .nil then return self
  do f over self~functions~subWords
    registry~unregister(f)
    registry~unregister('DB2TX.'f)
  end
  return self

/* read the texts of a column and index them. type: LINGUISTIC (a search word finds its other forms) or PRECISE */
::method enableTextColumn
  expose language columns
  use strict arg sql, table, column, type = 'LINGUISTIC', file = ''
  type = type~upper
  if wordpos(type, 'LINGUISTIC PRECISE') = 0 then .TextPart~refuse('text extender: the index type is LINGUISTIC or PRECISE, not "'type'"')
  key = (table'.'column)~upper
  if columns~hasIndex(key) then .TextPart~refuse('text extender:' key 'is enabled already')
  /* a file: the index is read from it when it fits, made equal to the table, and written back if that
     changed it. So an old file costs time, never a row. */
  ix = .nil
  if file \== '' then ix = .TextIndex~load(file, language, type == 'PRECISE')
  found = ix \== .nil
  if \found then ix = .TextIndex~new(language, type == 'PRECISE')
  c = .TextColumn~new(sql, table, column, type, ix, file)
  if found then c~origin = 'read from' file
  else if file \== '' then c~origin = 'made new:' .TextIndex~lastReason
  c~update
  columns[key] = c
  return c
::method disableTextColumn
  expose columns
  use strict arg table, column
  c = self~column(table, column)
  columns~remove((table'.'column)~upper)
  return c
::method updateIndex
  use strict arg table, column
  return self~column(table, column)~update
::method column
  expose columns
  use strict arg table, column
  key = (table'.'column)~upper
  if \columns~hasIndex(key) then .TextPart~refuse('text extender:' key 'is not enabled')
  return columns[key]
::method columns
  expose columns
  return columns~allIndexes~sort

/* ------------------------------------------------------------------ arguments, thesauri, what is said */
::method argument
  expose arguments
  use strict arg text
  if \arguments~hasIndex(text) then do
    if arguments~items >= 500 then arguments = .StringTable~new
    arguments[text] = .TextArgument~new(text, self)
  end
  return arguments[text]
/* a thesaurus of your own: a file with lines "term | relation | term" */
::method addThesaurus
  expose thesauri arguments
  use strict arg name, file
  thesauri[name~upper] = .TextThesaurus~new(file)
  arguments = .StringTable~new
  return thesauri[name~upper]
::method thesaurus
  expose thesauri language
  use strict arg name
  if name~upper == 'WORDNET' then if \thesauri~hasIndex('WORDNET') then thesauri['WORDNET'] = .TextWordnetThesaurus~new(language)
  if \thesauri~hasIndex(name~upper) then .TextPart~refuse('text extender: there is no thesaurus "'name'"')
  return thesauri[name~upper]
/* SAID "...": Boston Crab reads the texts. It is loaded when it is first asked for. */
::method said
  expose said
  use strict arg text
  if said == .nil then do
    signal on syntax name notHere
    p = .context~package~loadPackage('TextSaid.cls')
    said = p~findClass('TextSaid')~reading
    signal off syntax
  end
  return said~node(text)
notHere:
  .TextPart~refuse('text extender: SAID needs Boston Crab (oorexx_slam_bostoncrab) on REXX_PATH:' condition('O')~message)

/* ------------------------------------------------------------------ what SQL calls */
/* NoSQLServer's registry: the function, the values of its arguments, and the column each came from (or .nil) */
::method sqlFunction
  use strict arg name, values, references
  if name~left(6) == 'DB2TX.' then name = name~substr(7)
  if name == 'REFINE' then do
    if values[1] == .nil | values[2] == .nil then return .nil
    return self~refine(values[1]~string, values[2]~string)
  end
  if values[2] == .nil then .TextPart~refuse('text extender:' name 'needs a search argument')
  a = self~argument(values[2]~string)
  text = values[1]
  if text == .nil then do
    if name == 'HIGHLIGHT' then return .nil
    return 0
  end
  text = text~string
  ix = self~indexFor(name, references[1], text)
  select
    when name == 'CONTAINS' then return ix~contains(text, a)~request('string') + 0
    when name == 'NO_OF_MATCHES' then return ix~matches(text, a)
    when name == 'RANK' then return ix~rank(text, a)
    otherwise do
      before = '<<'
      after = '>>'
      if values~items > 2 then before = values[3]
      if values~items > 3 then after = values[4]
      return ix~highlight(text, a, before, after)
    end
  end
/* NoSQLServer's index path (v0.94-dev9): the rowids of the rows that can make "name(column, argument) operator
   wanted" true, or .nil when all rows must be read. Too many is allowed, too few is not. */
::method sqlRowids
  expose columns
  use strict arg name, engine, table, column, values, operator, wanted
  if name~left(6) == 'DB2TX.' then name = name~substr(7)
  if wordpos(name, 'CONTAINS NO_OF_MATCHES RANK') = 0 then return .nil
  if \datatype(wanted~string, 'N') then return .nil
  /* only where a text that does not fit, which gives 0, cannot be right */
  select
    when operator == '=' then if wanted = 0 then return .nil
    when operator == '>' then if wanted < 0 then return .nil
    when operator == '>=' then if wanted <= 0 then return .nil
    otherwise return .nil
  end
  key = (table'.'column)~upper
  if \columns~hasIndex(key) then return .nil
  return columns[key]~rowids(engine, table, column, self~argument(values[2]~string))
::method refine
  use strict arg one, two
  do t over .Array~of(one, two)
    a = self~argument(t)      /* both must be right by themselves */
  end
  return '('one') & ('two')'
/* the index of the column a value came from. The name in the statement may have an alias before it; when two
   tables have a column of that name, the one whose index has the text is meant. */
::method indexFor private
  expose columns
  use strict arg name, reference, text
  if reference == .nil then .TextPart~refuse('text extender: the first argument of' name 'is a text column')
  ref = reference~upper~changeStr('"', '')
  col = ref~substr(ref~lastPos('.') + 1)
  if columns~hasIndex(ref) then return columns[ref]~index
  found = .Array~new
  do key over columns~allIndexes~sort
    if key~substr(key~lastPos('.') + 1) == col then found~append(columns[key]~index)
  end
  if found~items = 0 then .TextPart~refuse('text extender: the column' reference 'is not enabled for text')
  if found~items > 1 then do ix over found
    if ix~numberOf(text) \== '' then return ix
  end
  return found[1]

/* the texts of one column that fit, the best first, without SQL: array of directories RANK MATCHES TEXT */
::method searchResult
  use strict arg table, column, argument
  ix = self~column(table, column)~index
  a = self~argument(argument)
  order = .Array~new
  hits = .StringTable~new
  do doc over ix~search(a)~allIndexes
    text = ix~documents[doc]~text
    r = .Directory~new
    r['TEXT'] = text
    r['RANK'] = ix~rank(text, a)
    r['MATCHES'] = ix~matches(text, a)
    hits[doc] = r
    order~append(format(1 - r['RANK'], 1, 4) doc~right(9, '0'))
  end
  out = .Array~new
  do o over order~sort
    if a~limit \== '' then if out~items >= a~limit then leave
    out~append(hits[o~word(2)~strip('L', '0')])
  end
  return out

/* ---------------------------------------------------------------------------------------------------------- */
/* an enabled column */
::class TextColumn public subclass TextPart
::attribute table get
::attribute column get
::attribute type get
::attribute index get
::attribute updated get      /* when its index was last made equal to the table */
::attribute file get
::attribute origin            /* where its index came from */
::method init
  expose sql table column type index updated file origin maps
  use strict arg sql, table, column, type, index, file = ''
  origin = 'made new'
  updated = ''
  maps = .StringTable~new
/* the rowids of the rows that fit an argument, or .nil: see TextRows. One map for each database file. */
::method rowids guarded
  expose index maps
  use strict arg engine, tableName, columnName, argument
  key = engine~path
  if \maps~hasIndex(key) then maps[key] = .TextRows~new(index)
  return maps[key]~find(engine, tableName, columnName, argument)
/* what the index path did: a directory READS (whole tables read), ANSWERS, SCANS (left to the engine) */
::method pathReport
  expose maps
  out = .Directory~new
  out['READS'] = 0
  out['ANSWERS'] = 0
  out['SCANS'] = 0
  do m over maps~allItems
    out['READS'] = out['READS'] + m~reads
    out['ANSWERS'] = out['ANSWERS'] + m~answers
    out['SCANS'] = out['SCANS'] + m~scans
  end
  return out
/* make the index equal to the table: new texts in, texts that are gone out. Returns "added removed". */
::method update
  expose sql table column index updated file maps
  r = sql~execute('SELECT' column 'FROM' table)
  if r~status \== 'SUCCESS' then .TextPart~refuse('text extender: cannot read' table'.'column':' r~message)
  now = .StringTable~new
  added = 0
  do row over r~rows
    v = row[column]
    if v == .nil then iterate
    now[v~string] = 1
  end
  removed = 0
  do t over index~texts
    if \now~hasIndex(t) then removed = removed + index~remove(t)
  end
  do t over now~allIndexes
    if index~numberOf(t) \== '' then iterate
    index~add(t)
    added = added + 1
  end
  if added + removed > 0 then do m over maps~allItems
    m~forget
  end
  updated = .DateTime~new~isoDate
  if file \== '' then if added + removed > 0 | \SysFileExists(file) then index~save(file)
  return added removed

/* ---------------------------------------------------------------------------------------------------------- */
/* Which rows of a table hold which text of the index. It is made by reading the table once, at a generation   */
/* that the database file itself counts. After that:                                                          */
/*   - the generation is the same: nothing changed;                                                           */
/*   - it is another: the engine names the changed rows, and these are read at every search from then on       */
/*     ("loose"), whatever they said before;                                                                  */
/*   - the engine cannot name them, or a text left the index: the table is read again.                        */
/* A row whose text the index does not have is loose too. So a row can be read for nothing but never missed.   */
::class TextRows public subclass TextPart
::attribute reads get
::attribute answers get
::attribute scans get
::method init
  expose index reads answers scans baseline removals
  use strict arg index
  reads = 0
  answers = 0
  scans = 0
  baseline = .nil
  removals = 0
::method find guarded
  expose index reads answers scans baseline removals held loose looseAtReading rowCount
  use strict arg engine, tableName, columnName, argument
  now = .nil
  if engine~hasMethod('GENERATION') & engine~hasMethod('CHANGEDSINCE') then now = engine~generation(tableName)
  key = self~rowidColumn(engine, tableName)
  if now == .nil | key == .nil then do      /* no count of changes, or no name for its rowid */
    scans = scans + 1
    return .nil
  end
  fresh = baseline \== .nil & removals = index~removals
  if fresh then if now \== baseline then do
    c = engine~changedSince(tableName, baseline)
    fresh = c['status'] == 'OK'
    if fresh then do
      do rowid over c['rowids']
        loose[rowid] = 1
      end
      baseline = c['generation']
      /* many changes: reading the table once is better than reading them at every search */
      fresh = loose~items <= looseAtReading + max(50, rowCount % 16)
    end
  end
  if \fresh then self~readTable(engine, tableName, columnName, key)
  out = .Array~new
  do doc over index~search(argument)~allIndexes
    if held~hasIndex(doc) then out~appendAll(held[doc]~subWords)
  end
  out~appendAll(loose~allIndexes)
  /* a row by its rowid costs about seven times what it costs in a scan (measured) */
  if rowCount > 50 & out~items > rowCount % 8 then do
    scans = scans + 1
    return .nil
  end
  answers = answers + 1
  return out
/* the next search reads the table */
::method forget guarded
  expose baseline
  baseline = .nil
::method readTable private
  expose index reads baseline removals held loose looseAtReading rowCount
  use strict arg engine, tableName, columnName, key
  held = .StringTable~new
  loose = .StringTable~new
  removals = index~removals
  /* the count first: a change between the two is then named again, not lost */
  baseline = engine~generation(tableName)
  rows = engine~table(tableName)~readRows
  rowCount = rows~items
  do row over rows
    text = row[columnName]
    if text == .nil then iterate
    doc = index~numberOf(text~string)
    if doc == '' then loose[row[key]] = 1
    else if held~hasIndex(doc) then held[doc] = held[doc] row[key]
    else held[doc] = row[key]
  end
  looseAtReading = loose~items
  reads = reads + 1
/* the column that is the rowid, or .nil */
::method rowidColumn private
  use strict arg engine, tableName
  do c over engine~table(tableName)~nativeTable~columns
    if c~rowidAlias then return c~name
  end
  return .nil

/* ---------------------------------------------------------------------------------------------------------- */
/* your own terms. A line is "term | relation | term"; # begins a remark. Any relation can be used.           */
/* NT (narrower) and BT (broader) are each other's opposite, SYN and RT hold both ways.                        */
::class TextThesaurus public subclass TextPart
::method init
  expose links
  use strict arg file
  links = .StringTable~new
  s = .Stream~new(file)
  if s~open('read') \== 'READY:' then .TextPart~refuse('text extender: cannot read the thesaurus' file)
  no = 0
  do while s~lines > 0
    no = no + 1
    line = s~linein~strip
    if line == '' | line~left(1) == '#' then iterate
    parse var line a '|' r '|' b
    a = a~strip~lower
    r = r~strip~upper
    b = b~strip~lower
    if a == '' | r == '' | b == '' then .TextPart~refuse('text extender: line' no 'of' file 'is not "term | relation | term"')
    self~link(a, r, b)
    select
      when r == 'NT' then self~link(b, 'BT', a)
      when r == 'BT' then self~link(b, 'NT', a)
      when r == 'SYN' | r == 'RT' then self~link(b, r, a)
      otherwise nop
    end
  end
  s~close
::method link private
  expose links
  use strict arg a, r, b
  key = a'|'r
  if \links~hasIndex(key) then links[key] = .Array~new
  if \links[key]~hasItem(b) then links[key]~append(b)
/* the terms reached from a term by a relation in at most depth steps */
::method expand
  use strict arg term, relation, depth = 1
  seen = .StringTable~new
  seen[term~lower] = 1
  out = .Array~new
  edge = .Array~of(term~lower)
  do depth
    next = .Array~new
    do t over edge
      do n over self~near(t, relation)
        if seen~hasIndex(n) then iterate
        seen[n] = 1
        out~append(n)
        next~append(n)
      end
    end
    if next~items = 0 then leave
    edge = next
  end
  return out
::method near
  expose links
  use strict arg term, relation
  if links~hasIndex(term'|'relation) then return links[term'|'relation]
  return .Array~new

/* the dictionary as a thesaurus: SYN, NT (kinds of it) and BT (what it is a kind of), for the most used
   meaning of the word as each part of speech. The steps go from meaning to meaning, not from word to word. */
::class TextWordnetThesaurus public subclass TextPart
::method init
  expose language
  use strict arg language
::method expand
  expose language
  use strict arg term, relation, depth = 1
  if wordpos(relation, 'SYN NT BT') = 0 then .TextPart~refuse('text extender: the thesaurus "wordnet" has SYN, NT and BT, not "'relation'"')
  edge = ''
  do b over self~forms(term)
    edge = edge language~synsetsOf(b, 1)
  end
  seen = .StringTable~new
  words = .StringTable~new
  words[term~lower] = 1
  out = .Array~new
  if relation == 'SYN' then depth = 1
  do depth
    next = ''
    do id over edge~subWords
      reached = id
      if relation \== 'SYN' then reached = language~step(id, relation == 'BT')
      do r over reached~subWords
        if seen~hasIndex(r) then iterate
        seen[r] = 1
        next = next r
        do w over language~wordsOf(r)
          if words~hasIndex(w) then iterate
          words[w] = 1
          out~append(w)
        end
      end
    end
    if next == '' then leave
    edge = next
  end
  return out
::method forms private
  expose language
  use strict arg term
  if term~words > 1 then return .Array~of(term~lower)
  return language~baseForms(language~normalise(term))~subWords

::requires 'TextPart.cls'
::requires 'TextIndex.cls'
::requires 'TextArgument.cls'
