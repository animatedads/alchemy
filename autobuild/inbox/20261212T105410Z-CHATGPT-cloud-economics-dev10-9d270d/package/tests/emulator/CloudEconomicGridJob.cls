/* Cloud Economics paper-workload fixture for the real Grid Emulator job API.
 * Source: original Cloud Economics architecture Tom Dyer; implementation
 * ChatGPT. This is an ordinary ooRexx application, no emulator mocks.
 * Semantics: process (baseline_usd, managed_usd) pairs; additive partial
 * sums are associative and replica-safe at the declared precision.
 * The grid owns job placement, execution, fencing, backup and residency.
 */
::class CloudEconomicGridJob public
::method module_version class
  return '0.1-dev10'
::method module_lastChanged class
  return '2026-12-12'
::method init
  expose entries blockSize
  use strict arg data, blockSize
  entries=.array~new
  do line over data~makeArray('0a'x)
    line=line~strip('T','0d'x)~strip
    if line=='' then iterate
    entries~append(line)
  end
::method steps
  expose entries blockSize
  return (entries~items+blockSize-1)%blockSize
::method zero
  return '0 0 0'
::method add
  use strict arg a,b
  numeric digits 30
  parse var a aa ab ac
  parse var b ba bb bc
  return (aa+ba) (ab+bb) (ac+bc)
::method compute
  expose entries blockSize
  use strict arg k
  numeric digits 30
  sumBaseline=0; sumManaged=0; count=0
  do i=(k-1)*blockSize+1 to min(k*blockSize,entries~items)
    row=entries[i]
    parse var row original ',' managed
    original=original~strip; managed=managed~strip
    if datatype(original,'N')==0 | datatype(managed,'N')==0 then ,
      raise syntax 93.900 array('invalid economic input row')
    if original+0<0 | managed+0<0 then ,
      raise syntax 93.900 array('negative economic input row')
    sumBaseline=sumBaseline+original
    sumManaged=sumManaged+managed
    count=count+1
  end
  return sumBaseline sumManaged count
::method report
  use strict arg totals
  numeric digits 30
  parse var totals baseline managed count
  if count+0=0 then return 'NO_EVIDENCE PAPER_ONLY'
  saving=baseline-managed
  /* Grid emits this as an application report; no posting or spending. */
  return 'PAPER_ONLY count='count 'unmanaged_usd='baseline ,
    'managed_usd='managed 'model_saving_usd='saving
