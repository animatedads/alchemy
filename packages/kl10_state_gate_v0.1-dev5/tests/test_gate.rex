/* Native ooRexx synthetic KL10_STATE/1 fixture tests. Never promote fake state. */
numeric digits 30
parse arg work opt
if work="" then work="/tmp"
base=work || '/kl10-gate-test-' || time('S')
left=base || '-left.state'
right=base || '-right.state'
gate=.KL10StateGate~new
call make left,0,0,0,0
call make right,0,0,0,0
r=gate~compare(left,right)
call eq r['status'],'INTEGRITY_VERIFIED_CANDIDATE','same architecture integrity-checked candidate'
call eq r['qualified'],0,'matching snapshots cannot self-qualify'
call eq r['left']['digestVerified'],1,'canonical memory digest independently verified'
call eq r['left']['words'],512,'exact 512-word page'
call make right,1,0,0,0
r=gate~compare(left,right)
call eq r['status'],'DIVERGED','APR must be compared'
call has r['differences'],'MISMATCH APR','APR difference detail'
call has gate~explain(r),'APR.irqFlags left=0 right=8192','field-level APR explanation'
call make right,0,1,0,0
r=gate~compare(left,right)
call has r['differences'],'MISMATCH AC/0/2','AC left-half divergence'
call has gate~explain(r),'AC/0/2 left=0 right=262144','AC value explanation'
call make right,0,0,1,0
r=gate~compare(left,right)
call has r['differences'],'MISMATCH MEMSHA256','memory digest mismatch'
/* The 512K word profile permits physical page 1023, but 256K does not.
 * These are address-bound checks, NOT installed-core authentication. */
call make right,0,0,0,0,1023
state=gate~inspect(right)
call eq gate~profileBounds(state,1024),'WITHIN_PROFILE_ONLY','last page in 512K profile'
call eq gate~profileBounds(state,512),'OUT_OF_PROFILE','page outside 256K profile'
r=gate~compare(left,right)
call has r['differences'],'MISSING_RIGHT PAGE/0','page-set discrepancy right'
call has r['differences'],'MISSING_LEFT PAGE/1023','page-set discrepancy left'
call has gate~explain(r),'PAGE/1023 left=<missing> right=PRESENT','missing page explanation'
call make right,0,0,0,1
call eq expectInvalid(right),1,'truncated PAGE/WORD sequence refused'
call make right,0,0,0,0,0,1,0
call eq expectInvalid(right),1,'unrecognized schema refused'
call make right,0,0,0,0,0,0,1
call eq expectInvalid(right),1,'missing AC refused'
call make right,0,0,0,0,0,0,0,'USER',0
call eq expectInvalid(right),0,'USER mode is legal architectural source state'
r=gate~compare(left,right)
call has gate~explain(r),'CPU.mode left=EXEC right=USER','CPU mode explanation'
call make right,0,0,0,0,0,0,0,'1',0
call eq expectInvalid(right),1,'numeric fake processor mode refused'
call make right,0,0,0,0,0,0,0,'EXEC',1
call eq expectInvalid(right),1,'mandatory PAG BUS refusal'
/* A copied digest must not conceal a changed WORD. */
call make right,0,0,0,0,0,0,0,'EXEC',0,1
call eq expectInvalid(right),1,'tampered WORD with unchanged digest refused'
call make right,0,0,0,0
file=.stream~new(right)
ignored=file~open('append')
ignored=file~lineOut('')
ignored=file~close
call eq expectInvalid(right),1,'extra empty record after END refused'
call make right,0,0,0,0,0,0,0,'EXEC',0,0,1
call eq expectInvalid(right),0,'DTE with canonical attached BUS accepted'
call make right,0,0,0,0,0,0,0,'EXEC',0,0,1,1
call eq expectInvalid(right),1,'DTE without BUS rejected'
call make right,0,0,0,0,0,0,0
call eq expectInvalid(right),0,'complete state structurally valid'
if opt='cli' then do
  call make work || '/cli-left.state',0,0,0,0
  call make work || '/cli-right.state',1,0,0,0
  call make work || '/cli-invalid.state',0,0,0,0,0,0,0,'EXEC',0,1
end
call sysFileDelete left
call sysFileDelete right
say 'PASS KL10StateGate native architectural candidate tests'
exit 0

make: procedure
 use arg path,aprBad,acBad,shaBad,shortPage,pageAt,badSchema,missingAc,modeText,omitPagBus,tamperWord,hasDte,dropDteBus
 if arg(6,'O') then pageAt=0
 if arg(7,'O') then badSchema=0
 if arg(8,'O') then missingAc=0
 if arg(9,'O') then modeText='EXEC'
 if arg(10,'O') then omitPagBus=0
 if arg(11,'O') then tamperWord=0
 if arg(12,'O') then hasDte=0
 if arg(13,'O') then dropDteBus=0
 file=.stream~new(path)
 ignore=file~open('write replace')
 ignored=file~lineOut('KL10_STATE 1')
 if badSchema then schema=copies('b',64)
 else schema='e99f958c094d51fbde38039c9f6d8d9d73280fa0c9ec129acd0f3eebdd7d4708'
 ignored=file~lineOut('SCHEMA' schema)
 ignored=file~lineOut('META evidence synthetic')
 ignored=file~lineOut('CPU 14050 0 0' modeText '1253190')
 do block=0 to 7
   do ac=0 to 15
     val=0
     if acBad & block=0 & ac=2 then val=262144
     if missingAc & block=7 & ac=15 then iterate
     ignored=file~lineOut('AC' block ac val)
   end
 end
 if omitPagBus then busCount=2
 else busCount=3
 if hasDte & \dropDteBus then busCount=busCount+1
 ignored=file~lineOut('BUSCOUNT' busCount)
 ignored=file~lineOut('BUS 0 APR KL10_APR_STATE/1')
 ignored=file~lineOut('BUS 4 PI KL10_PI_STATE/1')
 if \omitPagBus then ignored=file~lineOut('BUS 8 PAG KL10_PAG_STATE/1')
 if hasDte & \dropDteBus then ignored=file~lineOut('BUS 128 DTE KL10_DTE_STATE/4')
 if aprBad then ap=8192
 else ap=0
 ignored=file~lineOut('APR KL10_APR_STATE/1 resetCount=0 resetDone=1 aprIrq=0 irqEnable=0 irqFlags=' || ap)
 ignored=file~lineOut('PI KL10_PI_STATE/1 systemOn=0 channelsOn=0 programRequests=0 inProgress=0 resetCount=0')
 ignored=file~lineOut('PAG KL10_PAG_STATE/1 statusWord=0 conoZeroCount=0 conoCount=0 ebPtr=NIL ubPtr=NIL pageEnabled=1 tops20Page=1 tlbFlushCount=0 dataoCount=0 lastDatao=NIL currentAcBlock=0 previousAcBlock=0 previousContextSection=0')
 if hasDte then ignored=file~lineOut('DTE KL10_DTE_STATE/4 statusInternal=0 count=0 resetCount=0 servicePending=0 monitorMode=0 serviceCount=0 txHex=EMPTY rxHex=EMPTY')
 ignored=file~lineOut('PAGES 1')
 ignored=file~lineOut('PAGE' pageAt)
 n=512
 if shortPage then n=511
 do a=0 to n-1
   v=0
   if a=11 & (shaBad | tamperWord) then v=1
   ignored=file~lineOut('WORD' (a+pageAt*512) v)
 end
 if pageAt=0 then do
   if shaBad then digest='ee64e8b5882b214ae29de647a22991f5bdd4390a120d50eb4072aa1282df9c7d'
   else digest='c19ce38c2c344b0867e538907f3a780fe072a3b7ccbb22aebc404359b445f997'
 end
 else if pageAt=1023 then do
   if shaBad then digest='1e1974153b6ca121826c6ebb0c25d2f4e17c6d65d46927abc2ad703dc731193e'
   else digest='9f4688b8738a59d0ee062c0445d1cb3e63fb7e1834e46e6a922ad178a00b1c31'
 end
 else digest=copies('0',64)
 ignored=file~lineOut('MEMSHA256' digest)
 ignored=file~lineOut('END')
 ignore=file~close
 return

expectInvalid: procedure
 use arg path
 signal on syntax name bad
 gate=.KL10StateGate~new
 inspected=gate~inspect(path)
 return 0
bad:
 return 1

eq: procedure
 use arg actual, expected, label
 if actual\=expected then do
   say 'FAIL' label 'expected='expected 'actual='actual
   exit 1
 end
 return
has: procedure
 use arg array,text,label
 do elt over array
   if elt=text then return
 end
 say 'FAIL' label 'missing' text
 exit 1
::requires '../src/KL10StateGate.cls'
