/* run_disk_full.rex - Gemini's transform_file.rex, unmodified, with a
 * disk that fills up after 10 bytes of output.
 *
 * Run from this directory:
 *   rexx run_disk_full.rex
 */
signal on syntax name blewUp

call writeFile "input.txt", ,
  "the quick brown fox jumps over the lazy dog" || "0a"x

say "=== 1. no fault ==="
plan = .FaultPlan~new
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("transform_file.rex", "input.txt output.txt")
say "rc="rc "rewrites="runner~lastRewriteCount ,
    "injected="mgr~injectedCount
say "output.txt: ["readFile("output.txt")"]"
call showLedger mgr

say ""
say "=== 2. disk full after 10 bytes ==="
plan = .FaultPlan~new
plan~when("stream.write")~target("output.txt")~afterBytes(10) ,
    ~fail(.Fault~diskFull)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("transform_file.rex", "input.txt output.txt")
say "rc="rc "injected="mgr~injectedCount
say "output.txt holds" readFile("output.txt")~length ,
    "bytes: ["readFile("output.txt")"]"
say "The program said it wrote 44 bytes and exited 0.  Faithfully:"
say "charout raised NOTREADY (untrapped, so it continued) and"
say "returned 34, the bytes not written.  Nobody checked."
call showLedger mgr

say ""
say "=== 3. same disk, careful program ==="
plan = .FaultPlan~new
plan~when("stream.write")~target("output.txt")~afterBytes(10) ,
    ~fail(.Fault~diskFull)
mgr = .FaultSecurityManager~new(plan)
runner = .FaultRunner~new(mgr)
rc = runner~runFile("transform_file_careful.rex", ,
                    "input.txt output.txt")
say "rc="rc "injected="mgr~injectedCount
say "output.txt holds" readFile("output.txt")~length "bytes, and"
say "this time the program knows."
call showLedger mgr
exit 0

blewUp:
  say "SYNTAX:" condition("O")~message
  exit 1

::routine writeFile
  use arg name, data
  s = .stream~new(name)
  s~open("write replace")
  s~charout(data)
  s~close
::routine readFile
  use arg name
  s = .stream~new(name)
  if s~query("exists") = "" then return ""
  s~open("read")
  data = s~charin(1, s~chars)
  s~close
  return data
::routine showLedger
  use arg mgr
  say "ledger:"
  do entry over mgr~ledger
    say "  #"entry~seq entry~kind entry~operation entry~target ,
        "occ="entry~occurrence ,
        "bytes="entry~bytesBefore"+"entry~bytesAttempted ,
        "->" entry~decision entry~message
  end
::requires "../faultinject.cls"
