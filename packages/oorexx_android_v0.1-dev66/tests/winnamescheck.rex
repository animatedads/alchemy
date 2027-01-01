/* winnamescheck.rex: names a program writes the Windows way (winnames.cls): a path through its
   own folder from above, letters in the wrong case, a name without quotes.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
root = SysTempFileName('/tmp/winnames?????')
if \SysFileExists('/tmp') then root = SysTempFileName(directory()'/winnames?????')
call SysMkDir root; call SysMkDir root'/Ex1'; call SysMkDir root'/Ex1/Sub'
sub = root'/Ex1/Sub/'
call put sub'Helper.cls', '::routine hi public', '  return "hi"'
call put sub'one.rex', 'return hi()', '::requires "..\Ex1\Sub\helper.cls"'
call put sub'two.rex', 'return hi()', '::requires helper.cls'
call put sub'three.rex', 'return .UserDialog~id', '::requires ooDialog.cls'
call addWindowsNames root'/Ex1'
call directory root'/Ex1'                 -- (such a program is started from its own folder)
passed = 0; failed = 0
call check 'one.rex', 'hi', 'a path through its own folder from above'
call check 'two.rex', 'hi', 'a name without quotes, in the wrong case'
call check 'three.rex', 'UserDialog', 'ooDialog.cls without quotes'
say
say 'WINNAMESCHECK' passed 'passed,' failed 'failed'
return failed
check:
  parse arg , wanted, what
  got = ''
  signal on any name broke
  call (sub || arg(1))
  got = result
broke:
  if got == wanted then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what':' got; end
  return
put: procedure
  s = .stream~new(arg(1))
  s~open('write replace')
  do i = 2 to arg(); s~lineOut(arg(i)); end
  s~close
  return
::requires 'winnames.cls'
