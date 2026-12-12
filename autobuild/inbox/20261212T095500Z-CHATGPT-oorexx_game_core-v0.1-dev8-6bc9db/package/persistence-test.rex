passed=0
s=.GameState~new
s~put('actor','name','a:b'||'0a'x||'00'x)
s~put('actor','empty','')
t=.GameState~decode(s~encode)
call check t~get('actor','name')==s~get('actor','name'), 'binary scalar roundtrip'
call check t~get('actor','empty')=='', 'empty scalar'
call check t~get('missing','key')==.nil, 'missing field'
call check t~encode==s~encode, 'deterministic encoding'
store=.GameMemorySaveStore~new
service=.GameSaveService~new(store)
a=.Counter~new
service~register('player',a)
call check \service~load('none'), 'missing save'
a~count=42
call check service~save('manual'), 'manual save'
a~count=100
call check service~load('manual'), 'manual load'
call check a~count=42, 'restored state'
auto=.GameAutoSave~new(service,5,2)
auto~tick(4)
call check store~read('auto-1')==.nil, 'no premature autosave'
auto~tick(1)
call check store~read('auto-1')\==.nil, 'timed autosave'
a~count=55
auto~tick(5)
call check store~read('auto-2')\==.nil, 'rotating autosave'
a~count=66
call check auto~checkpoint, 'event checkpoint'
service~load('auto-1')
call check a~count=66, 'rotation replaces oldest'
disk=.GameFileSaveStore~new('.')
diskService=.GameSaveService~new(disk)
diskService~register('player',a)
a~count=17
call check diskService~save('qualification-save'), 'disk checkpoint'
a~count=23
call check diskService~save('qualification-save'), 'second disk generation'
fresh=.GameSaveService~new(.GameFileSaveStore~new('.'))
b=.Counter~new
fresh~register('player',b)
call check fresh~load('qualification-save'), 'fresh service loads disk'
call check b~count=23, 'new actor restores state'
f=.stream~new('./qualification-save.2.sav')
f~open('WRITE REPLACE'); f~charout('2'||'0a'x||'truncated'); f~close
call check fresh~load('qualification-save'), 'fallback after truncated latest'
call check b~count=17, 'previous generation retained'
call SysFileDelete './qualification-save.1.sav'
call SysFileDelete './qualification-save.2.sav'
say passed 'persistence checks PASS' 
exit 0
check: procedure expose passed
 use strict arg ok,label
 if \ok then do
 say 'FAIL' label
 exit 1
 end
 passed+=1
 say 'PASS' label
 return
::requires 'Persistence.cls'
::class Counter
::attribute count
::method init
 expose count
 count=0
::method saveState
 expose count
 use strict arg state,id
 state~put(id,'count',count)
::method restoreState
 expose count
 use strict arg state,id
 count=state~get(id,'count')+0
