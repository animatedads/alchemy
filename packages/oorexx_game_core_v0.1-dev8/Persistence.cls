/* Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
   Explicit scalar state records; no executable object deserialization. */
::class GameState public
::method init
 expose records
 records=.directory~new
::method put
 expose records
 use strict arg id,key,value
 if id=='' | key=='' then raise syntax 93.900 array('Empty state identity/key')
 if \value~isA(.String) then raise syntax 93.900 array('State values must be strings')
 if \records~hasIndex(id) then records[id]=.directory~new
 records[id][key]=value
::method get
 expose records
 use strict arg id,key,default=.nil
 if \records~hasIndex(id) then return default
 if \records[id]~hasIndex(key) then return default
 return records[id][key]
::method encode
 expose records
 out='GAMESTATE1' || '0a'x
 ids=records~allIndexes~sort
 do id over ids
   keys=records[id]~allIndexes~sort
   do key over keys
     out=out||id~c2x||':'||key~c2x||':'||records[id][key]~c2x||'0a'x
   end
 end
 return out||'END'||'0a'x
::method decode class
 use strict arg input
 if input~right(4)\=='END'||'0a'x then raise syntax 93.900 array('Incomplete checkpoint')
 parse var input header '0a'x rest
 if header\=='GAMESTATE1' then raise syntax 93.900 array('Unknown checkpoint format')
 state=self~new
 do while rest\=='END'||'0a'x
   parse var rest line '0a'x rest
   parse var line id ':' key ':' val
   if id=='' | key=='' | \id~datatype('X') | \key~datatype('X') then raise syntax 93.900 array('Invalid checkpoint record')
   if val\=='' then if \val~datatype('X') then raise syntax 93.900 array('Invalid checkpoint value')
   if length(id)//2 | length(key)//2 | length(val)//2 then raise syntax 93.900 array('Invalid checkpoint encoding')
   id=id~x2c; key=key~x2c
   if state~get(id,key)\==.nil then raise syntax 93.900 array('Duplicate checkpoint record')
   state~put(id,key,val~x2c)
 end
 return state

::class GameMemorySaveStore public
::method init
 expose slots
 slots=.directory~new
::method write
 expose slots
 use strict arg slot,encoded
 slots[slot]=encoded
 return .true
::method read
 expose slots
 use strict arg slot
 if \slots~hasIndex(slot) then return .nil
 return slots[slot]

::class GameSaveService public
::method init
 expose store actors
 use strict arg store
 actors=.directory~new
::method register
 expose actors
 use strict arg id,actor
 if id=='' | actors~hasIndex(id) then raise syntax 93.900 array('Invalid or duplicate save identity')
 if \actor~hasMethod('SAVESTATE') | \actor~hasMethod('RESTORESTATE') then raise syntax 93.900 array('Missing persistence methods')
 actors[id]=actor
::method checkpoint
 expose actors
 state=.GameState~new
 do id over actors~allIndexes~sort
   actors[id]~saveState(state,id)
 end
 return state
::method save
 expose store
 use strict arg slot
 return store~write(slot,self~checkpoint~encode)
::method load
 expose store actors
 use strict arg slot
 encoded=store~read(slot)
 if encoded==.nil then return .false
 state=.GameState~decode(encoded)
 do id over actors~allIndexes~sort
   actors[id]~restoreState(state,id)
 end
 return .true

::class GameAutoSave public
::method init
 expose service interval elapsed nextSlot slots
 use strict arg service,interval,slots=3
 if interval<=0 | slots<1 | \slots~datatype('W') then raise syntax 93.900 array('Invalid autosave configuration')
 elapsed=0; nextSlot=1
::method tick
 expose elapsed interval
 use strict arg dt
 if dt<0 then raise syntax 93.900 array('Negative elapsed time')
 elapsed+=dt
 if elapsed>=interval then do
   if self~checkpoint then elapsed=elapsed//interval
 end
::method checkpoint
 expose service nextSlot slots
 if \service~save('auto-'||nextSlot) then return .false
 nextSlot=nextSlot//slots+1
 return .true

/* Standalone disk provider. Two alternating files preserve the previous
   complete generation if a write is interrupted. Single writer only. */
::class GameFileSaveStore public
::method init
 expose root
 use strict arg root
::method path private
 expose root
 use strict arg slot,bank
 if slot=='' | verify(slot,'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-')\=0 then raise syntax 93.900 array('Invalid slot name')
 return root||'/'||slot||'.'||bank||'.sav'
::method candidate private
 use strict arg slot,bank
 signal on syntax name invalid
 f=.stream~new(self~path(slot,bank))
 if f~query('EXISTS')=='' then return .nil
 if f~open('READ')\=='READY:' then return .nil
 data=f~charin(1,f~chars)
 f~close
 parse var data generation '0a'x body
 if \generation~datatype('W') then return .nil
 if generation<1 then return .nil
 checked=.GameState~decode(body)
 return .array~of(generation,body,bank)
 invalid:
 return .nil
::method latest private
 use strict arg slot
 /* Validate even when both files are missing. */
 ignored=self~path(slot,1)
 a=self~candidate(slot,1); b=self~candidate(slot,2)
 if a==.nil then return b
 if b==.nil then return a
 if a[1]>=b[1] then return a
 return b
::method read
 use strict arg slot
 current=self~latest(slot)
 if current==.nil then return .nil
 return current[2]
::method write
 use strict arg slot,encoded
 checked=.GameState~decode(encoded)
 current=self~latest(slot)
 generation=1; bank=1
 if current\==.nil then do
   generation=current[1]+1
   bank=3-current[3]
 end
 f=.stream~new(self~path(slot,bank))
 if f~open('WRITE REPLACE')\=='READY:' then return .false
 remaining=f~charout(generation||'0a'x||encoded)
 closed=f~close
 if remaining\=0 then return .false
 verified=self~candidate(slot,bank)
 if verified==.nil then return .false
 return verified[1]=generation & verified[2]==encoded
