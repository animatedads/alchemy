/* Safety29: Chapter-10 summary matrix is explicit: executable vs wider-state seam. */
m=.IBM4361Machine~new(65536)
/* 19/30 summary entries have executable handlers in the current nucleus. */
yes=.array~of( -
  'B20B0000','0900','B7000000','82000000','B20D0000','B2130000', -
  'B2060000','B2080000','B20A0000','0800','80000000','B2070000', -
  'B6000000','B2120000','B2020000','B2090000','B2110000','AC000000','AD000000')
do inst over yes; call truth m~executor~supportsInstruction(inst),'expected supported '||inst; end

/* These 11 are deliberately not advertised until their wider facility exists. */
no=.array~of( -
  'B2000000', /* CONCS channel-set switching / MP */ -
  '8300',     /* DIAGNOSE model-dependent */ -
  'B2010000', /* DISCS channel-set switching / MP */ -
  'B2210000', /* IPTE DAT/TLB */ -
  'B1000000', /* LRA DAT */ -
  '85000000', /* READ DIRECT */ -
  'B2040000', /* SCK durable TOD state/manual control */ -
  'B2100000', /* SPX requires global prefix transform */ -
  'AE000000', /* SIGP multiprocessor */ -
  'E50100000000', /* TPROT DAT/protection */ -
  '84000000') /* WRITE DIRECT */
do inst over no; call truth \m~executor~supportsInstruction(inst),'expected seam '||inst; end

say 'PASS test_cpu_control_roundup_matrix'
exit 0
truth: procedure
  use arg actual,label
  if \actual then do; say 'FAIL' label; exit 1; end
return
::requires 'IBM4361.cls'
