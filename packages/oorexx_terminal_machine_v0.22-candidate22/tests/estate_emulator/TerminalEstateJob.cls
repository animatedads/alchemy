/* Terminal Machine estate admission job. All inputs are synthetic.
 * The job has no host session or transport authority.
 */
::class TerminalEstateJob public
::method init
  use strict arg data, rows
::method steps
  return 5
::method zero
  return 0
::method add
  use strict arg a, b
  return a + b
::method compute
  use strict arg k
  select
    when k == 1 then do
      p = .S3270ReferenceParser~parse("data: 41 42 00 20", 1, 4, 0, 0)
      if \p~ok then return 0
      return p~value~rowText(1) == "AB  "
    end
    when k == 2 then do
      p = .S3270ReferenceParser~parse("data: 41 42 43", 1, 4, 0, 0)
      return \p~ok & p~code == "S3270_ROW_WIDTH"
    end
    when k == 3 then do
      model = .PresentationSpace3270~new(2, 8)
      stream = .DataStream3270~new(model)
      cp = stream~codepage
      record = .Command3270~ERASE_WRITE || "02"x || -
        .Order3270~SBA || .Address3270~encode(0) || .Order3270~SF || "0C"x || cp~encode("SECRET")
      applied = stream~applyHostRecord(record)
      if \applied~ok then return 0
      projected = .TN3270Snapshot~fromModel(model, cp)
      if \projected~ok then return 0
      return projected~value~visibleText~pos("SECRET") == 0
    end
    when k == 4 then do
      machine = .TerminalEmulatorStateMachine~new("EMULATOR")
      initial = .directory~new
      initial["PC"] = 1
      created = machine~createComponent("CPU", initial, "ESTATE-CPU")
      if \created~ok then return 0
      cpu = created~value
      checkpoint = machine~checkpoint("before", "INSTRUCTION")
      cpu~put("PC", 2, "STEP")
      restored = machine~restore(checkpoint)
      return restored~ok & cpu~at("PC") == 1
    end
    when k == 5 then do
      signal on syntax name liveRejected
      rejected = .TerminalEmulatorStateMachine~new("LIVE_HOST")
      signal off syntax
      return 0
    end
    otherwise return 0
  end
liveRejected:
  signal off syntax
  return 1
::method report
  use strict arg total
  if total == 5 then return "Terminal Machine estate 5/5"
  return "Terminal Machine estate " || total || "/5"
::requires "S3270Reference.cls"
::requires "TN3270Snapshot.cls"
::requires "TerminalEmulatorJournal.cls"
