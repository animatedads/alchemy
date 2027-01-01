/* handcheck.rex: a file of a program handed to another app (.Intent's attach).  On the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
passed = 0; failed = 0
folder = SysTempFileName("/tmp/hand?????")
call SysMkDir folder
pdf = folder"/Visit 12.pdf"; txt = folder"/note.txt"
call lineOut pdf, "%PDF-1.4"; call lineOut pdf
call lineOut txt, "a note"; call lineOut txt
.Intent~shareFile(pdf, "Send the report", "Visit 12")
parse value .Android~ask("device.lastintent") with action "|" data "|" type "|" extras "|" title "|"
call check action == "android.intent.action.SEND", "a file is shared with SEND:" action
call check type == "application/pdf", "its type is known by its name:" type
call check title == "Send the report", "the chooser has the title"
call check extras~pos("u android.intent.extra.STREAM content://stand-in.handed/key/Visit 12.pdf") > 0, "the file goes as the stream"
call check extras~pos("s android.intent.extra.SUBJECT Visit 12") > 0, "the subject goes with it"
.Intent~openFile(pdf)
parse value .Android~ask("device.lastintent") with action "|" data "|" type "|" extras "|"
call check action == "android.intent.action.VIEW" & data~pos("Visit 12.pdf") > 0 & extras == "", "a file is opened with VIEW"
i = .Intent~new("SEND")~~attach(pdf)~~attach(txt)
i~start
parse value .Android~ask("device.lastintent") with action "|" data "|" type "|" extras "|"
call check action == "android.intent.action.SEND_MULTIPLE", "two files:" action
call check type == "*/" || "*", "of two types:" type
call check extras~pos("v android.intent.extra.STREAM") > 0 & extras~countStr("content://") == 2 & extras~pos("u android") == 0, "both go as one list"
call check refused(folder"/none.pdf"), "a file that is not there is refused"
say
say "HANDCHECK" passed "passed," failed "failed"
return failed
check:
  if arg(1) then do; passed = passed + 1; say "PASS " arg(2); end
  else do; failed = failed + 1; say "FAIL " arg(2); end
  return
refused: procedure
  signal on syntax
  .Intent~openFile(arg(1))
  return 0
syntax:
  return 1
::requires "intent.cls"
