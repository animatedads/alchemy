/* 512K-word synthetic stress fixture.  This is NOT a TOPS-20 checkpoint. */
numeric digits 30
parse arg work
if work='' then work='/tmp'
p=work || '/kl10-profile-512k-' || time('S') || '.state'
output=.stream~new(p)
ignored=output~open('WRITE REPLACE')
if output~state\='READY' then do
  say 'FAIL: cannot open 512K stress fixture'
  exit 1
end
ignored=output~lineOut('KL10_STATE 1')
ignored=output~lineOut('SCHEMA e99f958c094d51fbde38039c9f6d8d9d73280fa0c9ec129acd0f3eebdd7d4708')
ignored=output~lineOut('META source SYNTHETIC_NOT_GUEST')
ignored=output~lineOut('CPU 14050 0 0 EXEC 1253190')
do block=0 to 7
  do ac=0 to 15
    ignored=output~lineOut('AC' block ac 0)
  end
end
ignored=output~lineOut('BUSCOUNT 3')
ignored=output~lineOut('BUS 0 APR KL10_APR_STATE/1')
ignored=output~lineOut('BUS 4 PI KL10_PI_STATE/1')
ignored=output~lineOut('BUS 8 PAG KL10_PAG_STATE/1')
ignored=output~lineOut('APR KL10_APR_STATE/1 resetCount=0 resetDone=1 aprIrq=0 irqEnable=0 irqFlags=0')
ignored=output~lineOut('PI KL10_PI_STATE/1 systemOn=0 channelsOn=0 programRequests=0 inProgress=0 resetCount=0')
ignored=output~lineOut('PAG KL10_PAG_STATE/1 statusWord=0 conoZeroCount=0 conoCount=0 ebPtr=NIL ubPtr=NIL pageEnabled=1 tops20Page=1 tlbFlushCount=0 dataoCount=0 lastDatao=NIL currentAcBlock=0 previousAcBlock=0 previousContextSection=0')
ignored=output~lineOut('PAGES 1024')
do page=0 to 1023
  ignored=output~lineOut('PAGE' page)
  do offset=0 to 511
    ignored=output~lineOut('WORD' (page*512+offset) 0)
  end
end
ignored=output~lineOut('MEMSHA256 e2cc16920ea09ddf26f691dd403f01f811ee1a17b6333984c99a307ee0e62aa9')
ignored=output~lineOut('END')
ignored=output~close
state=.KL10StateGate~new~inspect(p)
if state['digestVerified']\=1 | state['words']\=524288 | state['pages']\=1024 then do
  say 'FAIL 512K authentic-size fixture validation'
  exit 1
end
if .KL10StateGate~new~profileBounds(state,1024)\='WITHIN_PROFILE_ONLY' then do
  say 'FAIL 512K profile capacity'
  exit 1
end
if .KL10StateGate~new~profileBounds(state,512)\='OUT_OF_PROFILE' then do
  say 'FAIL 256K profile capacity refusal'
  exit 1
end
ignored=sysFileDelete(p)
say 'PASS 512K-word native ooRexx integrity stress: 1024 pages / 524288 words'
exit 0
::requires '../src/KL10StateGate.cls'
