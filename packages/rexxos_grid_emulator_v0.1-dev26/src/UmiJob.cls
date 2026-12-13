/* UmiJob.cls -- a step job run in the MI's µMI (rexxos_grid_emulator v0.1-dev25).
   Architecture: Tom Dyer, 13 Dec 2026: the main MI gets "a bit of ooRexx which will allow them to run the code on a umi
   which sits entirely slotless, running the work.  It's during processing of work that things break and get hacked with
   overflows etc, so this isolates them in a box which has no doors and only a peep hole".
   Coding: Claude (Opus 5.5), grid chat.  The µMI and its mailbox ABI are ChatGPT's (lane rexxos-micro-mi).

   The parent MI never parses or runs the job's source.  This object stands where the job object stood, with the
   same four messages a ClusterPart sends (steps, zero, add, compute), and each one is a RUN in the µMI: the job's
   source plus a small adapter routine (umi_job) is LOADed once per µMI generation; the adapter makes the job object
   from the part's data and answers the one message.  The µMI keeps nothing between RUNs that the parent relies on.

   A step's compute is pure: it changes nothing outside the µMI.  So a µMI that CRASHED, ran past its DEADLINE, TRAPped
   or gave a reply the parent REFUSED is restarted by UmiHost and the same message is run again on the new generation,
   up to three attempts.  A Rexx error in the job is the job's own and is not retried: it is raised in the MI with the
   job's code, and the MI reports a JOB ERROR as it always has.  After three failed attempts the step is a JOB ERROR
   too; the MI, its other parts and its other jobs carry on.  Work with outside effects (durable and service jobs)
   does not run here in dev25: an outside effect after a crash is uncertain, and that needs the HELD rule first. */
::class UmiJob public
::method module_version class
  return "0.1-dev25"
::method module_lastChanged class
  return "2026-12-13"
::constant ATTEMPTS 3
::attribute host get
::method init
  expose host pkg className data rows part deadline mi
  use strict arg host, src, className, data, rows, part, deadline=30000, mi=.nil
  if \umiToken(part) then raise syntax 93.900 array("µMI job: part" part "is not a name the envelope can carry")
  if src~right(1)\=="0a"x then src=src"0a"x
  pkg=src || .UmiJob~adapter
::method adapter class        /* appended to the job's source: one routine that makes the job and answers one message */
  return "::routine umi_job public"                                                  || "0a"x ||,
         "  use strict arg args, job, step"                                         || "0a"x ||,
         "  parse var args cn '0a'x rows '0a'x op '0a'x a '0a'x b '0a'x data"      || "0a"x ||,
         "  cls=.context~package~findClass(cn)"                                     || "0a"x ||,
         "  if cls==.nil then raise syntax 93.900 array('class' cn 'is not in the job''s source')" || "0a"x ||,
         "  j=cls~new(data, rows)"                                                  || "0a"x ||,
         "  select"                                                                 || "0a"x ||,
         "    when op=='steps' then return j~steps"                                 || "0a"x ||,
         "    when op=='zero' then return j~zero"                                   || "0a"x ||,
         "    when op=='add' then return j~add(a, b)"                               || "0a"x ||,
         "    when op=='compute' then return j~compute(a)"                          || "0a"x ||,
         "    otherwise raise syntax 93.900 array('umi_job: unknown message' op)"   || "0a"x ||,
         "  end"                                                                    || "0a"x
::method steps
  return self~ask("steps", "", "", 0)
::method zero
  return self~ask("zero", "", "", 0)
::method add
  use strict arg a, b
  return self~ask("add", a, b, 0)
::method compute
  use strict arg k
  return self~ask("compute", k, "", k)
::method ask private
  expose host pkg className data rows part deadline mi
  use strict arg op, a, b, step
  a=a~string; b=b~string
  if a~pos("0a"x)>0 | b~pos("0a"x)>0 then raise syntax 93.900 array("µMI job: a value with a line feed in it cannot be carried")
  args=className || "0a"x || rows || "0a"x || op || "0a"x || a || "0a"x || b || "0a"x || data
  do attempt=1 to self~ATTEMPTS
    sha=host~load(pkg)                     /* once per generation: a new generation holds nothing */
    r=host~run(sha, "umi_job", part, step, attempt, args, deadline, "")
    if r~ok then return r~output
    if r~status=="REXX_ERROR" then do     /* the job's own error: raised here with its code, not retried */
      code=r~code; parse var code n "." m
      if \datatype(n, "W") | \datatype(m, "W") then code=93.900
      raise syntax (code) array("µMI" part op"("a"):" r~msg)
    end
    self~note(part op"("a") attempt" attempt":" r~status r~msg"; µMI generation now" host~gen)
  end
  raise syntax 93.900 array("µMI gave up on" part op"("a") after" self~ATTEMPTS "attempts, last" r~status r~msg)
::method note private
  expose mi
  use strict arg text
  if mi==.nil then .error~lineout("UMI" text)
  else mi~log("UMI" text)
::requires "UmiHost.cls"
