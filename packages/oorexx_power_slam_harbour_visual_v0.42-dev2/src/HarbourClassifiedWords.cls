/* Power SLAM Harbour classified role-grid intake v0.42.
 * Architecture: Tom Dyer. Native ooRexx: ChatGPT GPT-6.
 * Source map: Tom Dyer, Claude (Opus 5.5), NSW Spatial Services ELVIS.
 * W water, L land, X unknown; height must NEVER imply role.
 */
::class HarbourClassifiedWords public
::attribute source get
::attribute columns get
::attribute rows get
::attribute resolution get
::attribute originE get
::attribute originN get
::attribute waterCount get
::attribute landCount get
::attribute unknownCount get
::method init
  expose source columns rows resolution originE originN labels waterCount landCount unknownCount
  use strict arg filename
  source=filename
  columns=0;rows=0;resolution=0;originE=0;originN=0
  waterCount=0;landCount=0;unknownCount=0
  labels=.array~new
  sawGrid=.false;sawEnd=.false
  do while lines(filename)>0
    line=linein(filename)~strip
    if line=='' | line~left(2)=='--' then iterate
    if line~left(9)=='grid mga ' then do
      if sawGrid then raise syntax 88.900 array('duplicate classification grid')
      parse var line 'grid mga' zone 'top left' originE originN 'step' resolution 'across' columns 'down' rows
      if zone\=56 | \datatype(originE,'N') | \datatype(originN,'N') | ,
        \datatype(resolution,'N') | \datatype(columns,'W') | \datatype(rows,'W') then ,
        raise syntax 88.900 array('invalid classification grid declaration')
      if resolution<=0 | columns<2 | rows<2 then ,
        raise syntax 88.900 array('invalid classification dimensions')
      originE=originE+0;originN=originN+0;resolution=resolution+0
      columns=columns+0;rows=rows+0
      sawGrid=.true
    end
    else if line~left(4)=='row ' then do
      if \sawGrid | sawEnd then raise syntax 88.900 array('role row before grid or after end')
      row=line~substr(5)~strip
      if row~length\=columns then raise syntax 88.900 array('wrong role row width')
      do c=1 to columns
        role=row~substr(c,1)
        select
          when role=='W' then waterCount+=1
          when role=='L' then landCount+=1
          when role=='X' then unknownCount+=1
          otherwise raise syntax 88.900 array('invalid classified cell')
        end
      end
      labels~append(row)
      if labels~items>rows then raise syntax 88.900 array('too many role rows')
    end
    else if line=='end' then do
      if sawEnd then raise syntax 88.900 array('duplicate role end')
      sawEnd=.true
    end
    else if line~left(10)=='water map ' then nop
    else raise syntax 88.900 array('unknown role map record')
  end
  call stream filename,'C','CLOSE'
  if \sawGrid | \sawEnd | labels~items\=rows then ,
    raise syntax 88.900 array('missing role grid, rows or end')
::method roleAt
  expose labels columns rows
  use strict arg col,row
  if \datatype(col,'W') | \datatype(row,'W') then return 'X'
  if col<1 | col>columns | row<1 | row>rows then return 'X'
  return labels[row]~substr(col,1)
::method evidence
  use strict arg provenance=''
  if provenance=='' then provenance=self~source
  e=.HarbourWordsRoleEvidence~new(provenance)
  do row=1 to self~rows
    do col=1 to self~columns
      role=self~roleAt(col,row)
      if role\=='X' then e~setCell(col,row,role)
    end
  end
  return e
::method compatibleWith
  /* Compare georeference and dimensions to the real height words header.
   * Internal height grid metadata are only partly exposed; parse source header.
   */
  use strict arg heightFile
  ok=.false
  do while lines(heightFile)>0
    line=linein(heightFile)~strip
    if line~left(9)=='grid mga ' then do
      parse var line 'grid mga' zone 'top left' e n 'step' step 'across' col 'down' row
      zone=zone~strip; e=e~strip; n=n~strip; step=step~strip; col=col~strip; row=row~strip
      if zone==56 & datatype(e,'N') & datatype(n,'N') & ,
        datatype(step,'N') & datatype(col,'W') & datatype(row,'W') then do
        ok=(abs(e-self~originE)<0.00001 & abs(n-self~originN)<0.00001 &,
          step=self~resolution & col=self~columns & row=self~rows)
      end
      leave
    end
  end
  call stream heightFile,'C','CLOSE'
  return ok

::requires 'SlamHarbourWordsScene.cls'
