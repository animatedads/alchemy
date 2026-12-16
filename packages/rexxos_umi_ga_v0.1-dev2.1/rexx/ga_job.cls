/* ga_job.cls -- rexxos_umi_ga dev2: build GA µMI jobs and read their results (docs/formats.md, docs/formats-dev2.md).
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Classes: Claude (Opus 5.5), 15-16 Dec 2026.
   The estate side of the job contract: the seed of dev5's GA Controller.  Pure ooRexx, no crypto, no I/O.

     job = .GaJob~new("J1.GA.ONEMAX")         -- every field has the contract's default
     job~populationSize = 200; job~genomeLength = 512
     args = job~blob                           -- slot directory + GA.CONFIG [+ GA.POPULATION]
     out = .GaOutput~new(bulkOutBytes)          -- after the µMI's OK
     say out~generations out~bestFitness

   dev2 (ProtocolVersion 2, set automatically when a dev2 field is used):
     job = .GaJob~new("J2.GA.RASTRIGIN")
     job~genomeType = 4; job~fitnessType = 2; job~crossover = 4; job~mutation = 4
     job~lowerBound = -5.12; job~upperBound = 5.12; job~mutationStep = 0.1     -- decimal; encoded to the nearest double
     job~reference = .GaJob~tspReference(distances)                         -- GA.TSP / GA.KNAPSACK only
   Doubles: .GaJob~f64(decimal) gives the 8 bytes of the nearest binary64 (ties to even); f64decode(bytes) gives the
   exact decimal value back.  Exact in ooRexx arithmetic for magnitudes 2^-200 .. 2^1023; zero is +0.
*/

::class GaJob public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-16"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::attribute job
::attribute protocolVersion        -- .nil: 2 when any dev2 field is used, else 1
::attribute genomeType             -- 1 binary, 2 u64, 3 i64, 4 f64, 5 permutation
::attribute mutation               -- 1 bits, 2 integer replace, 3 integer perturb, 4 double perturb, 5 swap, 6 inversion
::attribute fitnessType            -- 1 integer, 2 double
::attribute lowerBound             -- integer or decimal (genome types 2-4)
::attribute upperBound
::attribute mutationStep           -- mutations 3 and 4
::attribute reference              -- a GA.REFERENCE codec string, or .nil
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
         returnPopulation statisticsInterval population protocolVersion genomeType mutation fitnessType lowerBound -
         upperBound mutationStep reference
  use strict arg job
  island = 1; populationSize = 100; genomeLength = 256; maximise = .true
  selection = 1; tournamentSize = 3; crossover = 1; elites = 2
  mutationRate = 2**31 % 256; crossoverRate = 1717986918           -- 1/L and 0.8
  policy = 1; generationLimit = 50; evaluationLimit = 0; target = 0
  seed = 12345; randomMode = 1; memoryLimit = 24 * 1048576; instructionSet = 1
  returnPopulation = .false; statisticsInterval = 1; population = .nil
  protocolVersion = .nil; genomeType = 1; mutation = 1; fitnessType = 1
  lowerBound = 0; upperBound = 0; mutationStep = 0; reference = .nil

/* the version the configuration declares */
::method version
  expose protocolVersion genomeType mutation fitnessType lowerBound upperBound mutationStep reference
  if protocolVersion \== .nil then return protocolVersion
  if genomeType \= 1 | mutation \= 1 | fitnessType \= 1 | lowerBound \= 0 | upperBound \= 0 | mutationStep \= 0 -
     | reference \== .nil then return 2
  return 1

/* a bound or step as 8 bytes: integers for genome types 2 and 3, the nearest double for type 4 */
::method value8 private
  expose genomeType
  use strict arg v
  if genomeType = 4 then return .GaJob~f64(v)
  return le(v, 8)

/* the nearest IEEE 754 binary64 to a decimal number, ties to even: 8 little-endian bytes */
::method f64 class
  use strict arg v
  numeric digits 400
  if \datatype(v, "N") then raise syntax 93.900 array("f64: not a number:" v)
  if v = 0 then return copies("00"x, 8)
  sign = 0
  if v < 0 then do
    sign = 1; v = -v
  end
  if v < 2**-200 | v >= 2**1024 then raise syntax 93.900 array("f64: magnitude outside 2^-200 .. 2^1024:" v)
  e = 0
  do while v >= 2**(e + 1)
    e = e + 1
  end
  do while v < 2**e
    e = e - 1
  end
  scaled = v * 2**(52 - e)                          -- in [2^52, 2^53)
  m = trunc(scaled)
  frac = scaled - m
  if frac > 0.5 | (frac = 0.5 & m // 2 = 1) then m = m + 1
  if m = 2**53 then do
    m = 2**52; e = e + 1
  end
  if e > 1023 then raise syntax 93.900 array("f64: overflows binary64:" v)
  return le(sign * 2**63 + (e + 1023) * 2**52 + (m - 2**52), 8)

/* GA.REFERENCE for GA.TSP: an n x n array of arrays of integer distances (docs/formats-dev2.md 3) */
::method tspReference class
  use strict arg d
  n = d~items
  r = .MutableBuffer~new("GARF")
  r~append(le(1, 2), le(32, 2), le(1, 4), le(n, 4), le(0, 8), le(0, 8))
  do a = 1 to n
    do b = 1 to n
      r~append(le(d[a][b], 8))
    end
  end
  return r~string

/* GA.REFERENCE for GA.KNAPSACK: arrays of weights and values, and the capacity */
::method knapsackReference class
  use strict arg weights, values, capacity
  n = weights~items
  r = .MutableBuffer~new("GARF")
  r~append(le(1, 2), le(32, 2), le(2, 4), le(n, 4), le(capacity, 8), le(0, 8))
  do i = 1 to n
    r~append(le(weights[i], 8))
  end
  do i = 1 to n
    r~append(le(values[i], 8))
  end
  return r~string

/* Q31 from a decimal probability, exactly as written: 0.8 -> 1717986918 (truncated) */
::method q31 class
  use strict arg probability
  numeric digits 30
  return trunc(probability * 2**31)

::method config
  expose job island populationSize genomeLength maximise selection tournamentSize crossover elites mutationRate -
         crossoverRate policy generationLimit evaluationLimit target seed randomMode memoryLimit instructionSet -
         returnPopulation statisticsInterval genomeType mutation fitnessType lowerBound upperBound mutationStep
  numeric digits 40
  if length(job) > 64 then raise syntax 93.900 array("job identity longer than 64 bytes")
  v = self~version
  c = .MutableBuffer~new("GACF")
  c~append(le(v, 2), le(256, 2), le(island, 8), left(job, 64, "00"x))
  c~append(le(populationSize, 4), le(genomeType, 4), le(genomeLength, 4), le(1, 4), le(maximise, 4))
  c~append(le(selection, 4), le(tournamentSize, 4), le(crossover, 4), le(mutation, 4), le(elites, 4))
  c~append(le(mutationRate, 4), le(crossoverRate, 4), le(generationLimit, 8), le(evaluationLimit, 8))
  c~append(le(seed, 8), le(randomMode, 4), le(0, 4), le(0, 4), le(0, 4), le(memoryLimit, 8))
  if fitnessType = 2 & policy // 8 >= 4 then t = .GaJob~f64(target)
  else t = le(target, 8)
  c~append(le(instructionSet, 4), le(policy, 4), t, le(fitnessType, 4), le(returnPopulation, 4))
  c~append(le(statisticsInterval, 4))
  if v = 1 then c~append(copies("00"x, 52))
  else do
    if genomeType = 1 | genomeType = 5 then c~append(copies("00"x, 28))
    else do
      step = mutationStep
      c~append(copies("00"x, 4), self~value8(lowerBound), self~value8(upperBound))
      if step = 0 then c~append(copies("00"x, 8))
      else c~append(self~value8(step))
    end
    c~append(copies("00"x, 24))
  end
  if c~length \= 256 then raise syntax 93.900 array("GA.CONFIG is" c~length "bytes, not 256")
  return c~string

/* the job input: slot directory, then GA.CONFIG, then GA.POPULATION if any */
::method blob
  expose population reference
  numeric digits 40
  slots = .array~of(.array~of(1, self~config))
  if population \== .nil then slots~append(.array~of(2, population))
  if reference \== .nil then slots~append(.array~of(4, reference))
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
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-16"
::method module_version
  return self~class~module_version
::method module_lastChanged
  return self~class~module_lastChanged

::attribute bytes get
::attribute genomeType get
::attribute fitnessType get         -- 1 integer, 2 double: fitness values are then exact decimals (f64decode)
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
  expose bytes slots termination generations evaluations island nextId bestId bestFitness bestGenome statistics -
         genomeType fitnessType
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
  genomeType = ule(substr(rs, 9, 4)); fitnessType = ule(substr(rs, 21, 4))
  bestId = ule(substr(rs, 25, 8)); bestFitness = self~fitness(substr(rs, 41, 8)); bestGenome = substr(rs, 65)
  ss = slots[258]                                   -- 0x102 GA.STATISTICS
  statistics = .array~new
  do i = 0 to ule(substr(ss, 13, 4)) - 1
    r = substr(ss, 33 + 48 * i, 48)
    d = .directory~new
    d~generation = ule(substr(r, 1, 8)); d~evaluations = ule(substr(r, 9, 8))
    d~best = self~fitness(substr(r, 17, 8)); d~worst = self~fitness(substr(r, 25, 8))
    if fitnessType = 2 then d~sum = f64decode(substr(r, 33, 8))
    else d~sum = ule(substr(r, 33, 8)) + sle(substr(r, 41, 8)) * 2**64
    statistics~append(d)
  end

::method fitness private
  expose fitnessType
  use strict arg bytes
  if fitnessType = 2 then return f64decode(bytes)
  return sle(bytes)

::method population
  expose slots
  return slots[260]                                 -- 0x104 GA.POPULATION, or .nil

/* the returned population as a valid GA.POPULATION input: the same records in id order.  An output population is in
   population order (elites first, best first), and an input population must have strictly increasing ids
   (docs/formats.md 5), so feeding one back needs this reordering; it also fixes generation 0's order. */
::method populationById
  expose slots
  p = slots[260]
  if p == .nil then return .nil
  numeric digits 40
  count = ule(substr(p, 17, 4)); stride = 16 + ule(substr(p, 21, 4))
  recs = .array~new
  do i = 0 to count - 1
    recs~append(substr(p, 65 + i * stride, stride))
  end
  recs = recs~sortWith(.GaRecordIdOrder~new)
  out = .MutableBuffer~new(left(p, 64))
  do r over recs
    out~append(r)
  end
  return out~string

::class GaRecordIdOrder                             -- population records by their u64 id
::method compare
  use strict arg a, b
  numeric digits 40
  x = ule(left(a, 8)); y = ule(left(b, 8))
  if x < y then return -1
  if x > y then return 1
  return 0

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
::routine f64decode public                           -- binary64 bytes -> the exact decimal value (or NaN / Infinity)
  use strict arg bytes
  numeric digits 400
  b = x2d(c2x(reverse(bytes)))
  sign = b >= 2**63
  if sign then b = b - 2**63
  e = b % 2**52
  m = b // 2**52
  if e = 2047 then do
    if m \= 0 then return "NaN"
    if sign then return "-Infinity"
    return "Infinity"
  end
  if e = 0 then v = m * 2**-1074
  else v = (m + 2**52) * 2**(e - 1075)
  if sign then v = -v
  return v / 1                                     -- exact; division drops the trailing zeros
::routine f64text public                             -- 17 significant digits, for logs
  use strict arg v
  if \datatype(v, "N") then return v
  numeric digits 17
  return v + 0
