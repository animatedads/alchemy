/* crashscope.rex OUT_DIR -- is Starfall's crash a crash?  It is put on Rexx-tronics' oscilloscope beside a real one:
   a 1 kg steel block that meets the floor at 2 m/s in Physics World, heard by a microphone half a metre up (the estate's own
   test_physics_block_impact_microphone, with five modes in place of one: their pitches and damping are my choice).
   Files in OUT_DIR: crash.wav (the noise Starfall had up to 0.1-dev5) and new.wav (GameTone~crash) are made
   when they are not there; heard.wav, a recording of new.wav, is looked at when it is there.
   Architecture: Tom Dyer.  Bench: rexxtronics 0.1-dev33, physics_world 0.1-dev16.  This test: Claude (Opus 5.6).  CPL 1.0. */
numeric digits 20
parse arg dir
if \SysFileExists(dir"/crash.wav") then .GameTone~noise(260, 0.8)~save(dir"/crash.wav")
if \SysFileExists(dir"/new.wav") then .GameTone~crash~save(dir"/new.wav")
call look "block", block(), dir
do name over .array~of("crash", "new", "heard")
  if SysFileExists(dir"/"name".wav") then call look name, .WavProbe~new(dir"/"name".wav"), dir
end
exit 0

::routine look                           -- 250 ms on the scope from the moment it starts; what a technician would read off
  use strict arg name, probe, dir
  rate = 22050
  first = .VirtualOscilloscope~new~acquireSignal(probe, 0, probe~length, rate)
  top = max(first~maxVoltage - probe~rest, probe~rest - first~minVoltage)
  start = 0
  do s over first~samples
    if abs(s~voltage - probe~rest) > top / 50 then do
      start = s~timePs
      leave
    end
  end
  trace = .VirtualOscilloscope~new~acquireSignal(probe, start, 250000000000, rate)
  out = .Stream~new(dir"/"name".csv")
  out~open("write replace")
  levels = .array~new; crossings = .array~new; high = 0; n = 0; count = 0; last = 0
  do s over trace~samples
    v = (s~voltage - probe~rest) / top
    out~lineout(v~format(, 4))
    high = max(high, abs(v))
    if last < 0 then if v >= 0 then count = count + 1
    last = v; n = n + 1
    if n == 220 then do                  -- 10 ms
      levels~append(high); crossings~append(count * 100)
      high = 0; n = 0; count = 0
    end
  end
  out~close
  peak = 0; at = 0; fallen = "more than 250"
  do i = 1 to levels~items
    if levels[i] > peak then do
      peak = levels[i]; at = i
    end
  end
  do i = levels~items to at by -1
    if levels[i] >= peak / 10 then leave
    fallen = (i - at) * 10
  end
  say left(name, 6) "loudest in 10 ms no." at"; a tenth of that after" fallen "ms; waves a second, first 50 ms:" mean(crossings, 1, 5)", next 50:" mean(crossings, 6, 10)
::routine mean
  use strict arg list, a, b
  t = 0
  do i = a to min(b, list~items)
    t = t + list[i]
  end
  return (t / (b - a + 1))~format(, 0)

/* a sound file clipped to the scope: it answers VOLTAGEAT, 1 V at full scale */
::class WavProbe
::attribute rest get
::attribute length get                   -- picoseconds
::method init
  expose bytes rate count rest length
  use strict arg file
  in = .Stream~new(file)
  in~open("read")
  all = in~charIn(1, in~chars)
  in~close
  rate = all~substr(25, 4)~reverse~c2d
  p = all~pos("data")
  bytes = all~substr(p + 8)
  count = bytes~length % 2; rest = 0
  length = (count - 1) * 1000000000000 % rate
::method voltageAt
  expose bytes rate count
  use strict arg ps
  i = (ps * rate / 1000000000000)~format(, 0)
  if i < 0 | i >= count then return 0
  return bytes~substr(i * 2 + 1, 2)~reverse~c2d(2) / 32768

::routine block
  numeric digits 40
  ctx = .Maths~defaultContext
  world = .PhysicalWorld~new(.OpticalMedium~air, .AcousticMedium~air)
  pose = .PhysicalPose~new(.MathVector3~new(0, '0.20', 0, ctx), .nil, ctx)
  body = .OpticalBody~new('1kg-steel-block', .BoxShape~new('0.1', '0.1', '0.1', ctx), .nil, pose)
  cm10 = .Units~q(10, .Units~centimetre)
  hull = .RigidContactHull~box(cm10, cm10, cm10, ctx)
  block = .HullRigidBodyState~new(body, .MechanicsMassProperties~solidBox(1, '0.1', '0.1', '0.1'), hull, .MathVector3~new(0, '-2', 0, ctx), .nil, .false, '0.1')
  floor = .CollisionSurface~new(.MathVector3~new(0, 0, 0, ctx), .MathVector3~new(0, 1, 0, ctx), '0.1', .nil, '0.5')
  mechanics = .GeneralContactMechanicsSolver~new(world, .MathVector3~new(0, '-9.80665', 0, ctx))
  mechanics~addBody(block); mechanics~addPlane(floor)
  mechanics~step(.Units~q(100, .Units~millisecond))
  coupler = .StructuralAcousticCoupler~new
  /* five modes share what one had (5 kg each, not 1): else Physics World refuses, as they would ring with more energy than the blow lost */
  do mode over .array~of("430 0.02", "1000 0.02", "1830 0.015", "2900 0.012", "4700 0.01")
    parse var mode pitch damping
    coupler~addMode(.StructuralVibrationMode~new('ring'pitch, block, .MathVector3~new(0, '-0.05', 0, ctx), .MathVector3~new(0, 1, 0, ctx), -
      .Units~q(5, .Units~kilogram), .Units~q(pitch, .Units~hertz), .Units~q(damping, .Units~one), .Units~q(100, .Units~centimetre~power(2))))
  end
  coupler~consumeMechanicsStep(mechanics)
  ear = .AcousticMicrophone~new('mic', .PhysicalPose~new(.MathVector3~new(0, '0.5', 0, ctx), .nil, ctx))
  buffer = .MechanicalImpactAcousticRenderer~render(coupler, .AcousticSolver~new(world), ear, .Units~q(300, .Units~millisecond), .Units~q(22050, .Units~hertz), mechanics~time)
  say "block  hits with" buffer~peakAbsPressure~format(, 1) "Pa at the microphone;" mechanics~contactEvents~items "contact"
  return .MicProbe~new(buffer)

::class MicProbe                         -- the microphone's wire, from the moment of the blow
::attribute rest get
::attribute length get
::method init
  expose mic from rest length
  use strict arg buffer
  mic = .LinearMicrophoneTransducer~new('MIC', .Units~q('0.001', .Units~volt / .Units~pascal), '2.5 V', '0 V', '5 V')
  mic~bindAcousticBuffer(buffer)
  from = (buffer~startTime * .SimTime~PS_PER_S)~round; rest = 2.5; length = 290000000000
::method voltageAt
  expose mic from
  use strict arg ps
  return mic~voltageAt(from + ps)

::options digits 30
::requires "GameSound.cls"
::requires 'RexxTronicsAcoustics.cls'
::requires 'MechanicalAcoustics.cls'
::requires 'ContactDynamics.cls'
