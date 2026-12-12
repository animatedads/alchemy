/* BundySlamGridJob -- read-only JCL deck qualification under estate emulator.
 * Architecture: Tom Dyer. Adaptation: ChatGPT, 12 Dec 2026.
 * Emulator StepJob contract: init(data,rows), steps, zero, add, compute(k), report.
 * No network, shell, JES, catalogue, volume, or file write.
 * A repeated compute(k) ALWAYS replays from card 1 to card k*rows; thus a
 * resumed/relocated MI observes the same preceding-card memory and result.
 * Never train the SLAM TESTED tier on simulation output as if it were JES.
 */
::class BundySlamGridJob public
::method module_version class
  return '0.2.2'
::method module_lastChanged class
  return '2026-12-12'
::method init
  expose text records batch
  use strict arg data, rows
  if \datatype(rows, 'W') | rows < 1 then raise syntax 93.900 array('positive integer batch rows required')
  batch = rows
  text = data
  records = text~makeArray('0a'x)
  /* In the Grid runner the data header is removed and the data body ends in LF.
     An empty trailing split is not a physical card. */
  if records~items > 0 then do
    if records[records~items] == '' then records~delete(records~items)
  end
  if records~items < 1 then raise syntax 93.900 array('empty JCL deck')
::method steps
  expose records batch
  return (records~items + batch - 1) % batch
::method zero
  return 0
::method add
  use strict arg a, b
  return a + b
::method compute
  expose records batch
  use strict arg k
  if \datatype(k, 'W') | k < 1 | k > self~steps then raise syntax 93.900 array('bad grid replay step')
  upto = min(k * batch, records~items)
  d = .BundySlam~new('MVS-3.8J', 'EMULATOR:UK-RESIDENT')
  prefix = ''
  do i = 1 to upto
    card = records[i]
    /* Files supplied to Grid carry LF physical-card boundaries; no normalising
       of card columns is allowed, even for blank or unusual records. */
    prefix = prefix || card || '0a'x
    d~feedCard(card)
  end
  if d~cards~items \= upto | d~roundTrip \== prefix then ,
    raise syntax 98.900 array('JCL card position/bytes changed during grid replay at step ' || k)
  if upto == records~items then d~finish
  if d~diagnostics~items \= 0 then ,
    raise syntax 98.900 array('JCL structural diagnostics during grid replay at step ' || k)
  return 1
::method report
  use strict arg verified
  if verified \= self~steps then raise syntax 98.900 array('grid lost a JCL prefix')
  return 'BUNDY VERIFIED ' || verified || ' STEPS (NOT JES QUALIFIED)'
::requires 'BundySlam.cls'
