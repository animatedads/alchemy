/* ga_job.cls -- rexxos_umi_ga dev1: build GA µMI jobs and read their results (docs/formats.md).
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Classes: Claude (Opus 5.5), 15 Dec 2026.
   The estate side of the job contract: the seed of dev5's GA Controller.  Pure ooRexx, no crypto, no I/O.

     job = .GaJob~new("J1.GA.ONEMAX")         -- every field has the contract's default
     job~populationSize = 200; job~genomeLength = 512
     args = job~blob                           -- slot directory + GA.CONFIG [+ GA.POPULATION]
     out = .GaOutput~new(bulkOutBytes)          -- after the µMI's OK
     say out~generations out~bestFitness
*/

::class GaJob public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-15"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::attribute job
::attribute island
::attribute populationSize
::attribute genomeLength
::attribute maximise
::attribute selection              -- 1 tournament, 2 rank, 3 uniform
::attribute tournamentSize
::attribute crossover              -- 1 single-point, 2 two-point, 3 uniform
::attribute elites
::attribute mutationRate           -- Q31: probability = v / 2**31
::attribute crossoverRate          -- Q31
::attribute policy                 -- bit0 generations, bit1 evaluations, bit2 target
::attribute generationLimit
::attribute evaluationLimit
::attribute target
::attribute seed
::attribute randomMode             -- 1 deterministic, 2 independent (estate-seeded)
::attribute memoryLimit
::attribute instructionSet         -- bit0 scalar, 1 SSE2, 2 AVX2, 3 AVX-512
::attribute returnPopulation
::attribute statisticsInterval
::attribute population             -- a GA.POPULATION codec string, or .nil

::method init
  expose job island populationSize genomeLength maximise selection tournamentSize crossover elites mutationRate -
         crossoverRate policy generationLimit evaluationLimit target seed randomMode memoryLimit instructionSet -
         returnPopulation statisticsInterval population
  use strict arg job
  island = 1; populationSize = 100; genomeLength = 256; maximise = .true
  selection = 1; tournamentSize = 3; crossover = 1; elites = 2
  mutationRate = 2**31 % 256; crossoverRate = 1717986918           -- 1/L and 0.8
  policy = 1; generationLimit = 50; evaluationLimit = 0; target = 0
  seed = 12345; randomMode = 1; memoryLimit = 24 * 1048576; instructionSet = 1
  returnPopulation = .false; statisticsInterval = 1; population = .nil

/* Q31 from a decimal probability, exactly as written: 0.8 -> 1717986918 (truncated) */
::method q31 class
  use strict arg probability
  numeric digits 30
  return trunc(probability * 2**31)

::method config
  expose job island populationSize genomeLength maximise selection tournamentSize crossover elites mutationRate -
         crossoverRate policy generationLimit evaluationLimit target seed randomMode memoryLimit instructionSet -
         returnPopulation statisticsInterval
  numeric digits 40
  if length(job) > 64 then raise syntax 93.900 array("job identity longer than 64 bytes")
  c = .MutableBuffer~new("GACF")
  c~append(le(1, 2), le(256, 2), le(island, 8), left(job, 64, "00"x))
  c~append(le(populationSize, 4), le(1, 4), le(genomeLength, 4), le(1, 4), le(maximise, 4))
  c~append(le(selection, 4), le(tournamentSize, 4), le(crossover, 4), le(1, 4), le(elites, 4))
  c~append(le(mutationRate, 4), le(crossoverRate, 4), le(generationLimit, 8), le(evaluationLimit, 8))
  c~append(le(seed, 8), le(randomMode, 4), le(0, 4), le(0, 4), le(0, 4), le(memoryLimit, 8))
  c~append(le(instructionSet, 4), le(policy, 4), le(target, 8), le(1, 4), le(returnPopulation, 4))
  c~append(le(statisticsInterval, 4), copies("00"x, 52))
  if c~length \= 256 then raise syntax 93.900 array("GA.CONFIG is" c~length "bytes, not 256")
  return c~string

/* the job input: slot directory, then GA.CONFIG, then GA.POPULATION if any */
::method blob
  expose population
  numeric digits 40
  slots = .array~of(.array~of(1, self~config))
  if population \== .nil then slots~append(.array~of(2, population))
  dirLen = 16 + 24 * slots~items
  total = dirLen
  do s over slots
    total += length(s[2])
  end
  dir = .MutableBuffer~new("GADR")
  dir~append(le(1, 2), le(slots~items, 2), le(total, 8))
  body = .MutableBuffer~new
  offset = dirLen
  do s over slots
    dir~append(le(s[1], 4), le(0, 4), le(offset, 8), le(length(s[2]), 8))
    body~append(s[2])
    offset += length(s[2])
  end
  return dir~string || body~string

/* ------------------------------------------------------------------------------------------------------------------ */
::class GaOutput public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-15"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::attribute bytes get
::attribute slots get              -- slot id -> its bytes
::attribute termination get
::attribute generations get
::attribute evaluations get
::attribute island get
::attribute nextId get
::attribute bestId get
::attribute bestFitness get
::attribute bestGenome get
::attribute statistics get         -- array of directories: generation evaluations best worst sum

::method init
  expose bytes slots termination generations evaluations island nextId bestId bestFitness bestGenome statistics
  use strict arg bytes
  numeric digits 40
  if left(bytes, 4) \== "GADR" then raise syntax 93.900 array("GA output: no slot directory")
  n = ule(substr(bytes, 7, 2))
  if ule(substr(bytes, 9, 8)) \= length(bytes) then raise syntax 93.900 array("GA output: total length differs")
  slots = .table~new
  do i = 0 to n - 1
    e = substr(bytes, 17 + 24 * i, 24)
    slots[ule(left(e, 4))] = substr(bytes, ule(substr(e, 9, 8)) + 1, ule(substr(e, 17, 8)))
  end
  st = slots[262]                                   -- 0x106 GA.STATUS
  termination = ule(substr(st, 13, 4)); generations = ule(substr(st, 17, 8))
  evaluations = ule(substr(st, 25, 8)); island = ule(substr(st, 33, 8)); nextId = ule(substr(st, 41, 8))
  rs = slots[257]                                   -- 0x101 GA.RESULT
  bestId = ule(substr(rs, 25, 8)); bestFitness = sle(substr(rs, 41, 8)); bestGenome = substr(rs, 65)
  ss = slots[258]                                   -- 0x102 GA.STATISTICS
  statistics = .array~new
  do i = 0 to ule(substr(ss, 13, 4)) - 1
    r = substr(ss, 33 + 48 * i, 48)
    d = .directory~new
    d~generation = ule(substr(r, 1, 8)); d~evaluations = ule(substr(r, 9, 8))
    d~best = sle(substr(r, 17, 8)); d~worst = sle(substr(r, 25, 8))
    d~sum = ule(substr(r, 33, 8)) + sle(substr(r, 41, 8)) * 2**64
    statistics~append(d)
  end

::method population
  expose slots
  return slots[260]                                 -- 0x104 GA.POPULATION, or .nil

/* ------------------------------------------------------------------------------------------------------------------ */
::routine le public                                 -- little-endian unsigned (negative: two's complement)
  use strict arg value, width
  numeric digits 40
  if value == .true then value = 1
  if value == .false then value = 0
  if value < 0 then value = 2**(8 * width) + value
  return reverse(x2c(d2x(value, 2 * width)))
::routine ule public
  numeric digits 40
  use strict arg bytes
  return x2d(c2x(reverse(bytes)))
::routine sle public
  numeric digits 40
  use strict arg bytes
  v = x2d(c2x(reverse(bytes)))
  if v >= 2**(8 * length(bytes) - 1) then v = v - 2**(8 * length(bytes))
  return v
