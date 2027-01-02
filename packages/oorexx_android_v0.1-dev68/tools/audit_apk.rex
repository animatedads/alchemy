#!/usr/bin/env rexx
/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* audit_apk.rex APK READELF DEXDUMP                                          */
/* A static check of the app package.  It cannot say the app runs: only a     */
/* handset can.  It says the package is not broken in the ways that are       */
/* known to stop one: a library that is missing or has a versioned name, a    */
/* segment not aligned for 16 KB pages, no image for an ABI, a Java native    */
/* method with no C++ function registered for it.                             */
/* Exit code: the number of failures.                                         */
parse arg apk readelf dexdump .
if apk == '' then do
  say 'usage: audit_apk.rex APK [READELF [DEXDUMP]]'
  say '  READELF defaults to readelf.  Without DEXDUMP the Java checks are skipped and said so.'
  return 99
end
if readelf == '' then readelf = 'readelf'
failures = 0
checks = 0
systemLibs = .set~of('libc.so', 'libm.so', 'libdl.so', 'liblog.so', 'libandroid.so')
tempRoot = value('TMPDIR',,'ENVIRONMENT')
if tempRoot == '' then tempRoot = '/tmp'
work = SysTempFileName(tempRoot'/audit????')
if work == '' then work = tempRoot'/audit'time('S')
call SysMkDir work
address system 'unzip -q -o' apk '-d' work
names = .array~new
address system 'unzip -Z1' apk with output using (names)

abis = .set~new
loop name over names
  if name~startsWith('lib/') then abis~put(name~word(1)~changeStr('/',' ')~word(2))
end
call check abis~items > 0, 'the package has native libraries ('abis~makeArray~sort~toString(,' ')')'

loop abi over abis~makeArray~sort
  present = .set~new
  loop name over names
    if name~startsWith('lib/'abi'/') then present~put(filespec('name', name))
  end
  loop lib over present~makeArray~sort
    path = work'/lib/'abi'/'lib
    call check lib~right(3) == '.so' & lib~left(3) == 'lib', abi lib 'has a name Android will unpack (lib*.so)'
    dyn = .array~new
    address system readelf '-dW' path with output using (dyn)
    loop line over dyn
      if line~pos('(NEEDED)') > 0 then do
        parse var line '[' needed ']'
        call check present~hasIndex(needed) | systemLibs~hasIndex(needed), abi lib 'needs' needed', which is in the package or the system'
      end
      if line~pos('(SONAME)') > 0 then do
        parse var line '[' soname ']'
        call check soname == lib | lib == 'librexximage.so', abi lib 'has the SONAME' soname
      end
    end
    seg = .array~new
    address system readelf '-lW' path with output using (seg)
    aligned = .true
    loop line over seg
      if line~word(1) == 'LOAD' then do
        align = line~word(line~words)
        if x2d(align~substr(3)) // 16384 \== 0 then aligned = .false
      end
    end
    call check aligned, abi lib 'has every LOAD segment aligned for 16 KB pages'
  end
  loop must over .array~of('librexx.so', 'librexxapi.so', 'liborxhost.so', 'libc++_shared.so')
    call check present~hasIndex(must), abi 'has' must
  end
  call check present~hasIndex('librexximage.so'), abi 'has the image builder (librexximage.so)'
end

loop must over .array~of('assets/rexx/console.rex', 'assets/rexx/selftest.rex', 'assets/rexx/js.cls', 'assets/rexx/android.cls', 'assets/rexx/intent.cls', 'assets/rexx/access.cls', 'assets/rexx/oodnative.cls', 'assets/rexx/parser/DebugSettings.cls', 'assets/rexx/androidcheck.rex', 'assets/rexx/nativekit.rex', 'assets/rexx/nativeapp.rex', 'assets/rexx/nativepaint.rex', 'assets/rexx/rxa.cls', 'assets/rexx/winnames.cls', 'assets/rexx/winnames.rex', 'assets/rexx/ooDialog.cls', 'assets/rexx/oodWeb.cls', 'assets/rexx/ooShapes.cls', 'assets/rexx/oodKdeIcons.txt', 'assets/rexx/oodhello.rex', 'assets/rexx/oodcheck.rex', 'assets/rexx/sketch.rex', 'assets/rexx/intents.rex', 'assets/rexx/access.rex', 'assets/web/ood.html', 'assets/web/oodbridge.js', 'assets/rexx/json.cls', 'assets/rexx/CoreClasses.orx', 'assets/rexx/StreamClasses.orx', 'assets/rexx/CommandClasses.orx', 'assets/rexx/PlatformObjects.orx', 'classes.dex', 'AndroidManifest.xml')
  call check names~hasItem(must), 'the package has' must
end

/* every Java native method of RexxHost must be in the JNI table by name */
if dexdump == '' then do
  say 'SKIP  the Java native methods against liborxhost.so (no DEXDUMP given)'
  address system 'rm -rf' work
  say
  say checks 'checks,' failures 'failed'
  return failures
end
dex = .array~new
address system dexdump work'/classes.dex' with output using (dex)
jni = work'/lib/'abis~makeArray~sort[1]'/liborxhost.so'
strings = .array~new
address system 'strings' jni with output using (strings)
inHost = .false
nativeCount = 0
callbackCount = 0
methodName = ''
loop line over dex
  if line~pos('Class descriptor') > 0 then inHost = line~pos('Lcom/rasenfalcon/oorexx/RexxHost;') > 0
  if \inHost then iterate
  if line~pos('name          :') > 0 then parse var line "'" methodName "'"
  if line~pos('access        :') > 0 then do
    if line~pos('NATIVE') > 0 then do
      nativeCount += 1
      call check strings~hasItem(methodName), 'the Java native method' methodName 'is named in liborxhost.so'
    end
    if methodName == 'onOutput' | methodName == 'onInput' | methodName == 'onCommand' | methodName == 'onWebEval' | methodName == 'onWebNext' | methodName == 'onAndroidBatch' | methodName == 'onAndroidNext' then
    do
      callbackCount += 1
      call check strings~hasItem(methodName), 'the callback' methodName 'that liborxhost.so looks up exists in Java'
    end
  end
end
call check nativeCount == 3, 'RexxHost has 3 native methods (found' nativeCount')'
call check callbackCount == 7, 'RexxHost has the 7 callbacks liborxhost.so looks up (found' callbackCount')'
call check strings~hasItem('com/rasenfalcon/oorexx/RexxHost'), 'liborxhost.so registers on the class the package has'

address system 'rm -rf' work
say
say checks 'checks,' failures 'failed'
return failures

check: procedure expose failures checks
  use arg ok, what
  checks += 1
  if ok then say 'PASS ' what
  else do
    failures += 1
    say 'FAIL ' what
  end
  return
