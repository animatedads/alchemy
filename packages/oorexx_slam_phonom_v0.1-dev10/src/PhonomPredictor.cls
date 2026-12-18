/* Phonom SLAM v0.1-dev6.  Deterministic, local, phoneme/T9/context ranking. */
::class PhonomPredictor public

::method init
  expose lex phoneIndex digitIndex globalWords bigrams trigrams priorMass loadedAccent
  use strict arg modelDirectory,accentPath=.nil
  self~loadProfile(modelDirectory)
  loadedAccent = .nil
  if accentPath \== .nil then self~loadAccentProfile(accentPath)
  numeric digits 18
  lex = .directory~new
  phoneIndex = .directory~new
  digitIndex = .directory~new
  globalWords = .array~new
  priorMass = 0
  tab = '09'x
  stream = .stream~new(modelDirectory || '/words.tsv')
  if stream~open('READ') \= 'READY:' then
    raise syntax 93.900 array ('Cannot open model words.tsv')
  do while stream~lines > 0
    line = stream~linein
    if line = '' then iterate
    parse var line word (tab) prior (tab) keys (tab) pronunciations
    lex[word] = .array~of(prior, keys, pronunciations)
    globalWords~append(word)
    priorMass += prior
    k = left(keys, min(3,length(keys)))
    do i = 1 to length(k)
      self~indexWord(digitIndex, left(k,i), word)
    end
    variants = pronunciations
    seen = .directory~new
    do while variants \= ''
      parse var variants variant '|' variants
      k1 = word(variant,1)
      k2 = subword(variant,1,2)
      if \seen~hasIndex(k1) then do
        seen[k1] = .true
        self~indexWord(phoneIndex,k1,word)
      end
      if k2 \= k1 & \seen~hasIndex(k2) then do
        seen[k2] = .true
        self~indexWord(phoneIndex,k2,word)
      end
    end
  end
  stream~close
  bigrams = self~loadContext(modelDirectory || '/bigrams.tsv')
  trigrams = self~loadContext(modelDirectory || '/trigrams.tsv')

::method indexWord private
  use strict arg index, key, w
  if \index~hasIndex(key) then index[key] = .array~new
  index[key]~append(w)

::method loadContext private
  use strict arg path
  ctxMap = .directory~new
  tab = '09'x
  stream = .stream~new(path)
  if stream~open('READ') \= 'READY:' then
    raise syntax 93.900 array ('Cannot open ' || path)
  priorKey = ''
  do while stream~lines > 0
    line = stream~linein
    if line = '' then iterate
    parse var line key (tab) total (tab) w (tab) count
    if key \= priorKey then do
      ctxMap[key] = .array~of(total,.directory~new)
      counts = ctxMap[key][2]
      priorKey = key
    end
    counts[w] = count
  end
  stream~close
  return ctxMap

::method vocabularySize
  expose lex
  return lex~items

::method profileId
  expose profileName
  return profileName

::method phonemeInventory
  expose inventory
  return inventory


::method loadAccentProfile
  expose loadedAccent
  use strict arg path
  /* Complete validation precedes any change to the current profile. */
  profile = .PhonomAccentProfile~new(path,self~profileId,self~phonemeInventory)
  loadedAccent = profile
  return profile

::method accentProfile
  expose loadedAccent
  return loadedAccent

::method requireAccent private
  expose loadedAccent
  use strict arg profile
  if profile == .nil then profile = loadedAccent
  if profile == .nil then raise syntax 93.900 array('No accent profile loaded')
  if \profile~isA(.PhonomAccentProfile) then raise syntax 93.900 array('Expected PhonomAccentProfile')
  if profile~modelProfile \== self~profileId | profile~inventory \== self~phonemeInventory then
    raise syntax 93.900 array('Accent profile incompatible with canonical model')
  return profile

::method allophoneToPhonemes
  use strict arg symbol,profile=.nil
  return self~requireAccent(profile)~parentCodes(symbol)

::method allophonesToPhonemes
  use strict arg evidence,profile=.nil
  return self~requireAccent(profile)~canonicalise(evidence)

::method phonemeToAllophones
  use strict arg phone,leftPhone='#',rightPhone='#',profile=.nil
  return self~requireAccent(profile)~realisePhone(phone,leftPhone,rightPhone)

::method wordToPhonemes
  expose lex
  use strict arg wordText,profile=.nil
  if profile \== .nil then self~requireAccent(profile)
  wordText = wordText~strip~lower
  answer = .array~new
  if \lex~hasIndex(wordText) then return answer
  variants = lex[wordText][3]
  do while variants \== ''
    parse var variants variant '|' variants
    answer~append(variant)
  end
  return answer

::method wordToAllophones
  use strict arg wordText,profile=.nil
  profile = self~requireAccent(profile)
  wordText = wordText~strip~lower
  answer = .array~new
  do phones over self~wordToPhonemes(wordText,profile)
    answer~append(.PhonomPronunciation~new(wordText,phones,profile~realise(phones),profile))
  end
  return answer

::method predictAllophones
  use strict arg history='',evidence='',keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  return self~predict(history,self~allophonesToPhonemes(evidence,profile),keys,limit,phoneMode,keyMode)


::method compatibleWeightedCandidates
  /* Evidence is an Array of Tables: surface token -> relative likelihood.
     Do not turn classifier posteriors into likelihoods implicitly. */
  use strict arg history,slots,keys='',phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  numeric digits 18
  profile = self~requireAccent(profile)
  evidence = .PhonomAcousticEvidence~new(profile,slots)
  candidates = self~compatibleCandidates(history,evidence~canonical,keys,phoneMode,keyMode)
  answer = .array~new
  do row over candidates
    best = 0
    selected = ''
    do variant over self~wordToPhonemes(row['WORD'],profile)
      factor = evidence~likelihood(variant,phoneMode)
      if factor > best then do
        best = factor
        selected = variant
      end
    end
    if best <= 0 then iterate
    row['BASE_SCORE'] = row['SCORE']
    row['ACOUSTIC_FACTOR'] = best
    row['SCORE'] = row['BASE_SCORE'] * best
    row['PHONES'] = selected
    answer~append(row)
  end
  return answer

::method predictWeightedAllophones
  use strict arg history,slots,keys='',limit=8,phoneMode='PREFIX',keyMode='PREFIX',profile=.nil
  numeric digits 18
  if \datatype(limit,'W') then raise syntax 93.900 array('limit must be an integer')
  if limit < 1 | limit > 100 then raise syntax 93.900 array('limit must be 1..100')
  best = .array~new
  do row over self~compatibleWeightedCandidates(history,slots,keys,phoneMode,keyMode,profile)
    at = best~items + 1
    do i = 1 to best~items
      old = best[i]
      if row['SCORE'] > old['SCORE'] | (row['SCORE'] = old['SCORE'] & row['WORD'] << old['WORD']) then do
        at = i
        leave
      end
    end
    if at > limit then iterate
    do i = min(limit,best~items+1) to at+1 by -1
      best[i] = best[i-1]
    end
    best[at] = row
  end
  return best

::method loadProfile private
  expose profileName inventory aliases
  use strict arg modelDirectory
  /* An explicit profile file is optional; the original model remains valid. */
  profileName = 'en-US-CMU'
  inventory = 'AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH'
  aliases = .directory~new
  f = .stream~new(modelDirectory || '/profile.tsv')
  if f~query('EXISTS') = '' then return
  if f~open('READ') \= 'READY:' then
    raise syntax 93.900 array ('Cannot open phone profile')
  tab = '09'x
  seenProfile = .false
  seenInventory = .false
  do while f~lines > 0
    line = f~linein
    if line = '' then iterate
    parse var line kind (tab) value (tab) target
    select
      when kind = 'PROFILE' then do
        if seenProfile | value = '' | target \= '' then raise syntax 93.900 array ('Invalid PROFILE row')
        profileName = value
        seenProfile = .true
      end
      when kind = 'PHONES' then do
        if seenInventory | value = '' | target \= '' then raise syntax 93.900 array ('Invalid PHONES row')
        inventory = value~upper~space
        tested = ''
        do i = 1 to words(inventory)
          q = word(inventory,i)
          if verify(q,'ABCDEFGHIJKLMNOPQRSTUVWXYZ') > 0 | wordpos(q,tested) > 0 then
            raise syntax 93.900 array ('Invalid or duplicate canonical phoneme')
          tested = (tested q)~space
        end
        seenInventory = .true
      end
      when kind = 'ALIAS' then do
        if value = '' | target = '' | verify(value,'ABCDEFGHIJKLMNOPQRSTUVWXYZ') > 0 | verify(target,'ABCDEFGHIJKLMNOPQRSTUVWXYZ') > 0 | aliases~hasIndex(value) then
          raise syntax 93.900 array ('Invalid phoneme alias')
        aliases[value] = target
      end
      otherwise raise syntax 93.900 array ('Unknown profile row: ' || kind)
    end
  end
  f~close
  if \seenProfile | \seenInventory then raise syntax 93.900 array ('Incomplete phoneme profile')
  do q over aliases~allIndexes
    if wordpos(q,inventory) > 0 | wordpos(aliases[q],inventory) = 0 then
      raise syntax 93.900 array ('Alias must resolve to a canonical phoneme')
  end

::method phoneSlots private
  expose inventory aliases
  use strict arg evidence
  slots = .array~new
  evidence = evidence~upper~space
  do i = 1 to words(evidence)
    alts = word(evidence,i)
    if left(alts,1) = '|' | right(alts,1) = '|' | pos('||',alts) > 0 then
      raise syntax 93.900 array ('Empty phone alternative')
    valid = ''
    do while alts \= ''
      parse var alts phone '|' alts
      if pos(right(phone,1),'012') > 0 then phone = left(phone,length(phone)-1)
      if aliases~hasIndex(phone) then phone = aliases[phone]
      if wordpos(phone,inventory) = 0 | phone = '' then
        raise syntax 93.900 array ('Unsupported phoneme: ' || phone)
      if wordpos(phone,valid) = 0 then valid = (valid phone)~space
    end
    slots~append(valid)
  end
  return slots

::method candidatePool private
  expose phoneIndex digitIndex globalWords
  use strict arg slots, keys, completePool=.false
  pool = .array~new
  seen = .directory~new
  if slots~items > 0 then do
    first = slots[1]
    if words(first) = 1 then do
      if slots~items = 1 then k = first
      else if words(slots[2]) = 1 then k = first slots[2]
      else k = ''
      if k \= '' then do
        if phoneIndex~hasIndex(k) then return .array~of(phoneIndex[k],.true)
        return .array~of(pool,.true)
      end
    end
    /* A union of alternative slots is not globally prior-sorted. */
    do i = 1 to words(first)
      p = word(first,i)
      if slots~items > 1 then do
        second = slots[2]
        do j = 1 to words(second)
          k = p word(second,j)
          if phoneIndex~hasIndex(k) then do w over phoneIndex[k]
            if \seen~hasIndex(w) then do
              seen[w] = .true
              pool~append(w)
            end
          end
        end
      end
      else if phoneIndex~hasIndex(p) then do w over phoneIndex[p]
        if \seen~hasIndex(w) then do
          seen[w] = .true
          pool~append(w)
        end
      end
    end
    return .array~of(pool,.false)
  end
  if keys \= '' then do
    k = left(keys,min(length(keys),3))
    if digitIndex~hasIndex(k) then return .array~of(digitIndex[k],.true)
    return .array~of(pool,.true)
  end
  if completePool then return .array~of(globalWords,.true)
  return .array~of(globalWords~section(1,min(100,globalWords~items)),.true)

::method contextWords private
  use strict arg b,t
  pool = .array~new
  seen = .directory~new
  do ctx over .array~of(b,t)
    if ctx == .nil then iterate
    do w over ctx[2]~allIndexes
      if \seen~hasIndex(w) then do
        seen[w] = .true
        pool~append(w)
      end
    end
  end
  return pool

::method matchedVariant private
  use strict arg variants, slots, mode
  do while variants \= ''
    parse var variants pronunciation '|' variants
    n = words(pronunciation)
    if n < slots~items then iterate
    if mode = 'COMPLETE' & n \= slots~items then iterate
    ok = .true
    do i = 1 to slots~items
      if wordpos(word(pronunciation,i),slots[i]) = 0 then do
        ok = .false
        leave
      end
    end
    if ok then return pronunciation
  end
  return ''

::method predict
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.true,.false)

::method predictExhaustive
  /* Reference path, deliberately skips top-K pruning. For qualification. */
  use strict arg history='', evidence='', keys='', limit=8, phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,limit,phoneMode,keyMode,.false,.false)

::method compatibleCandidates
  /* Complete compatible set: intentionally not ranked or top-K truncated.
     Enables a second likelihood engine to rescue a low-prior word. */
  use strict arg history='', evidence='', keys='', phoneMode='PREFIX', keyMode='PREFIX'
  return self~rank(history,evidence,keys,100,phoneMode,keyMode,.false,.true)


::method hasWord
  expose lex
  use strict arg wordText
  return lex~hasIndex(wordText)

::method nextWithFactors
  /* Exact top K for unconstrained next-word ranking. Factors are a sparse
     Table of positive multipliers on dictionary words; absent means 1.
     The aggregate is computed before truncation, without materialising
     the entire dictionary. */
  expose lex globalWords bigrams trigrams priorMass
  use strict arg history, factors, limit
  numeric digits 18
  if \datatype(limit,'W') then raise syntax 93.900 array('limit must be an integer')
  if limit < 1 | limit > 100 then raise syntax 93.900 array('limit must be 1..100')
  b = .nil
  t = .nil
  if history \== .nil then do
    h = history~lower~space
    n = words(h)
    p2 = '<s>'
    p1 = '<s>'
    if n > 0 then p1 = word(h,n)
    if n > 1 then p2 = word(h,n-1)
    b = bigrams[p1]
    t = trigrams[p2 p1]
  end
  if b == .nil then btotal = 0
  else btotal = b[1]
  if t == .nil then ttotal = 0
  else ttotal = t[1]
  candidates = .set~new
  weightedPrior = priorMass
  do w over factors~allIndexes
    if \lex~hasIndex(w) then raise syntax 93.900 array('factor word not in dictionary')
    f = factors[w]
    if \datatype(f,'N') then raise syntax 93.900 array('non-numeric factor')
    if f <= 0 then raise syntax 93.900 array('factor must be positive')
    if f = 1 then iterate
    candidates~put(w)
    weightedPrior += (f-1) * lex[w][1]
  end
  weightedB = 0
  weightedT = 0
  if b \== .nil then do w over b[2]~allIndexes
    if \lex~hasIndex(w) then iterate
    candidates~put(w)
    f = 1
    if factors~hasIndex(w) then f = factors[w]
    weightedB += b[2][w] * f
  end
  if t \== .nil then do w over t[2]~allIndexes
    if \lex~hasIndex(w) then iterate
    candidates~put(w)
    f = 1
    if factors~hasIndex(w) then f = factors[w]
    weightedT += t[2][w] * f
  end
  total = (weightedB * 1000000000 + 30 * weightedPrior) / (btotal + 30)
  total = (weightedT * 1000000000 + 8 * total) / (ttotal + 8)
  best = .array~new
  /* All exceptional rows first. For the remaining rows both context counts
     are zero and factor is one; the sorted prior is a monotone upper bound.
     Strict inequality preserves lexical tie-breaking even at the boundary. */
  do w over candidates
    row = lex[w]
    f = 1
    if factors~hasIndex(w) then f = factors[w]
    bc = 0
    tc = 0
    if b \== .nil then do
      if b[2]~hasIndex(w) then bc = b[2][w]
    end
    if t \== .nil then do
      if t[2]~hasIndex(w) then tc = t[2][w]
    end
    score = (bc * 1000000000 + 30 * row[1]) / (btotal + 30)
    score = (tc * 1000000000 + 8 * score) / (ttotal + 8)
    self~insertWeighted(best,limit,w,row,score,f,bc,tc)
  end
  do w over globalWords
    if candidates~hasIndex(w) then iterate
    row = lex[w]
    score = (30 * row[1]) / (btotal + 30)
    score = (8 * score) / (ttotal + 8)
    if best~items = limit then do
      if score < best[limit][2] then leave
    end
    self~insertWeighted(best,limit,w,row,score,1,0,0)
  end
  return .array~of(best,total)

::method insertWeighted private
  use strict arg best,limit,w,row,score,f,bc,tc
  numeric digits 18
  combined = score * f
  if best~items = limit then do
    worst = best[limit]
    if combined < worst[2] | (combined = worst[2] & w >> worst[1]['WORD']) then return
  end
  at = best~items + 1
  do i = 1 to best~items
    old = best[i]
    if combined > old[2] | (combined = old[2] & w << old[1]['WORD']) then do
      at = i
      leave
    end
  end
  if at > limit then return
  parse value row[3] with variant '|' .
  record = self~candidateRecord(w,score,variant,row,bc,tc)
  do i = min(limit,best~items+1) to at+1 by -1
    best[i] = best[i-1]
  end
  best[at] = .array~of(record,combined,f)

::method rank private
  expose lex bigrams trigrams
  use strict arg history, evidence, keys, limit, phoneMode, keyMode, fast, collect
  numeric digits 18
  if \datatype(limit,'W') then raise syntax 93.900 array ('limit must be an integer')
  if limit < 1 | limit > 100 then raise syntax 93.900 array ('limit must be 1..100')
  keys = keys~strip
  if verify(keys,'23456789') > 0 then raise syntax 93.900 array ('T9 keys must be 2..9')
  phoneMode = phoneMode~upper
  keyMode = keyMode~upper
  if (phoneMode \== 'PREFIX' & phoneMode \== 'COMPLETE') | (keyMode \== 'PREFIX' & keyMode \== 'COMPLETE') then
    raise syntax 93.900 array ('mode must be PREFIX or COMPLETE')
  slots = self~phoneSlots(evidence)
  if slots~items > 48 then raise syntax 93.900 array ('Too many phone slots (max 48)')
  b = .nil
  t = .nil
  if history \== .nil then do
    h = history~lower~space
    n = words(h)
    p2 = '<s>'
    p1 = '<s>'
    if n > 0 then p1 = word(h,n)
    if n > 1 then p2 = word(h,n-1)
    b = bigrams[p1]
    t = trigrams[p2 p1]
  end
  if b == .nil then btotal = 0
  else btotal = b[1]
  if t == .nil then ttotal = 0
  else ttotal = t[1]
  /* Hierarchical smoothed counts.  Scores use a common 10^9 scale.
     Pruned contexts omit some observed mass: scores are not calibrated
     confidences; all candidates are ranked on the same scale. */
  best = .array~new
  pools = self~candidatePool(slots, keys,collect)
  evidencePool = pools[1]
  sorted = pools[2]
  /* Context candidates can occur anywhere in the frequency-sorted index.
     Score them first, then all remaining words have a monotone prior bound.
     Never prune on an unordered index, or before context has been checked.
     Context-only needs the explicit context rows alongside its top 100 priors. */
  scanContext = \collect & ((sorted & fast & evidencePool~items > 150) | (slots~items = 0 & keys = ''))
  seen = .directory~new
  if scanContext then stages = .array~of(self~contextWords(b,t),evidencePool)
  else stages = .array~of(.array~new,evidencePool)
  do stage = 1 to 2
  do w over stages[stage]
    if scanContext then do
      if seen~hasIndex(w) then iterate
      if stage = 1 then seen[w] = .true
    end
    row = lex[w]
    if scanContext & stage = 2 & sorted & fast then do
      bound = (30 * row[1]) / (btotal + 30)
      bound = (8 * bound) / (ttotal + 8)
      if best~items = limit then do
        if bound < best[limit]['SCORE'] then leave
      end
    end
    if keys \= '' then do
      if keyMode = 'COMPLETE' then do
        if row[2] \== keys then iterate
      end
      else if left(row[2],length(keys)) \== keys then iterate
    end
    if slots~items > 0 then do
      variant = self~matchedVariant(row[3],slots,phoneMode)
      if variant = '' then iterate
    end
    else parse value row[3] with variant '|' .
    bc = 0
    tc = 0
    if b \== .nil then do
      if b[2]~hasIndex(w) then bc = b[2][w]
    end
    if t \== .nil then do
      if t[2]~hasIndex(w) then tc = t[2][w]
    end
    score = (bc * 1000000000 + 30 * row[1]) / (btotal + 30)
    score = (tc * 1000000000 + 8 * score) / (ttotal + 8)
    if collect then do
      best~append(self~candidateRecord(w,score,variant,row,bc,tc))
      iterate
    end
    /* Keep fractional scores internally so very small priors retain order. */
    if best~items = limit then do
      worst = best[limit]
      if score < worst['SCORE'] | (score = worst['SCORE'] & w >> worst['WORD']) then iterate
    end
    at = best~items + 1
    do j = 1 to best~items
      old = best[j]
      if score > old['SCORE'] | (score = old['SCORE'] & w << old['WORD']) then do
        at = j
        leave
      end
    end
    if at > limit then iterate
    entry = self~candidateRecord(w,score,variant,row,bc,tc)
    do j = min(limit,best~items+1) to at+1 by -1
      best[j] = best[j-1]
    end
    best[at] = entry
  end
  end
  return best


::method candidateRecord private
  use strict arg w, score, variant, row, bc, tc
  entry = .directory~new
  entry['WORD'] = w
  entry['SCORE'] = score
  entry['PHONES'] = variant
  entry['T9'] = row[2]
  entry['PRIOR'] = row[1]
  entry['BIGRAM'] = bc
  entry['TRIGRAM'] = tc
  return entry


/* Independent phone-slot likelihoods. Max pooling preserves ambiguous
   parents without multiplying evidence for synonymous labels. */
::class PhonomAcousticEvidence public
::attribute canonical get
::attribute profile get
::method init
  expose profile canonical factors
  use strict arg profile,slots
  numeric digits 18
  if \profile~isA(.PhonomAccentProfile) then raise syntax 93.900 array('Expected PhonomAccentProfile')
  if \slots~isA(.Array) then raise syntax 93.900 array('Expected evidence Array')
  if slots~items < 1 | slots~items > 48 then raise syntax 93.900 array('Expected 1..48 evidence slots')
  factors = .array~new
  canonical = ''
  do i = 1 to slots~items
    if \slots~hasIndex(i) then raise syntax 93.900 array('Sparse evidence Array')
    slot = slots[i]
    if \slot~isA(.Table) then raise syntax 93.900 array('Expected evidence Table')
    if slot~items = 0 then raise syntax 93.900 array('Empty evidence slot')
    parents = .table~new
    do symbol over slot~allIndexes
      weight = slot[symbol]
      if \datatype(weight,'N') then raise syntax 93.900 array('Non-numeric acoustic likelihood')
      if weight <= 0 | weight > 1 then raise syntax 93.900 array('Likelihood must be greater than 0 and at most 1')
      do code over profile~parentCodes(symbol)
        if parents~hasIndex(code) then parents[code] = max(parents[code],weight)
        else parents[code] = weight
      end
    end
    codes = .array~new
    do j = 1 to words(profile~inventory)
      code = word(profile~inventory,j)
      if parents~hasIndex(code) then codes~append(code)
    end
    canonical = (canonical codes~toString('L','|'))~space
    factors~append(parents)
  end
::method likelihood
  expose factors
  use strict arg pronunciation,mode='PREFIX'
  numeric digits 18
  mode = mode~upper
  if mode \== 'PREFIX' & mode \== 'COMPLETE' then raise syntax 93.900 array('Invalid phone mode')
  n = words(pronunciation)
  if n < factors~items then return 0
  if mode == 'COMPLETE' & n \= factors~items then return 0
  resultValue = 1
  do i = 1 to factors~items
    code = word(pronunciation,i)
    if \factors[i]~hasIndex(code) then return 0
    resultValue *= factors[i][code]
  end
  return resultValue

::requires 'PhonomAccentProfile.cls'
