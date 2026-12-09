/* Architecture: Tom Dyer. Qualification workload: ChatGPT.
 * Grid dev1 job: the input is a manifest of page ordinals, NOT resident bytes.
 * The host-owned test witness is in this interpreter's local environment.
 * This is an in-process native-core witness, not a production service or ACL.
 */
::class MemoryGridPageJob public
::method init
  expose ordinals rows ctx
  use strict arg data, rows
  ctx=.nil; ordinals=.array~new
  do line over data~makeArray('0a'x)
    line=line~strip
    if line=='' then iterate
    if \datatype(line,'W') | line<1 | line>128 then raise syntax 88.900 array('INVALID_PAGE_ORDINAL')
    ordinals~append(line+0)
  end
::method 'context='
  expose ctx
  use strict arg ctx
::method steps
  expose ordinals rows
  return (ordinals~items+rows-1)%rows
::method zero
  return '0 0 0'
::method add
  use strict arg a,b
  numeric digits 30
  return (word(a,1)+word(b,1)) (word(a,2)+word(b,2)) (word(a,3)+word(b,3))
::method compute
  expose ordinals rows ctx
  use strict arg k
  numeric digits 30
  total=self~zero
  do i=(k-1)*rows+1 to min(k*rows,ordinals~items)
    p=ordinals[i]
    if ctx==.nil then v=1 524288 (p*524288)  /* independent arithmetic reference */
    else v=.local['MF_GRID_WITNESS']~readPage(ctx,p)
    total=self~add(total,v)
  end
  return total
::method report
  use strict arg v
  return 'pages='word(v,1) 'bytes='word(v,2) 'byteSum='word(v,3)
