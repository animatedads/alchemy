/* Phonom accent boundary: admitted symbolic allophones and ordered
   context-dependent realisation rules. No acoustic model is inferred. */
::class PhonomAccentProfile public
::attribute id get
::attribute modelProfile get
::attribute inventory get

::method init
  expose id modelProfile inventory parents labels rules
  use strict arg path,expectedProfile,expectedInventory
  id = ''
  modelProfile = ''
  inventory = expectedInventory
  parents = .table~new
  labels = .table~new
  rules = .array~new
  f = .stream~new(path)
  if f~open('READ') \== 'READY:' then raise syntax 93.900 array('Cannot open accent profile')
  signal on syntax name closeOnError
  signal on notready name closeOnError
  tab = '09'x
  do while f~lines > 0
    line = f~linein
    if line == '' | left(line,1) == '#' then iterate
    parse var line kind (tab) a (tab) b (tab) c (tab) d
    select
      when kind == 'ACCENT' then do
        if countstr(tab,line) \= 2 | id \== '' | a == '' | b \== expectedProfile then
          raise syntax 93.900 array('Invalid or incompatible ACCENT header')
        if words(a) \= 1 | a~strip \== a then raise syntax 93.900 array('Invalid accent id')
        id = a
        modelProfile = b
      end
      when kind == 'MAP' then do
        if id == '' | countstr(tab,line) \= 3 | c == '' then raise syntax 93.900 array('Invalid MAP row')
        if words(a) \= 1 | a~strip \== a | pos('|',a) > 0 | a == '#' | a == '*' then
          raise syntax 93.900 array('Invalid allophone token')
        if wordpos(a,inventory) > 0 | parents~hasIndex(a) then raise syntax 93.900 array('Duplicate or canonical allophone token:' a)
        codes = self~splitChoices(b)
        do parent over codes
          if wordpos(parent,inventory) = 0 then raise syntax 93.900 array('Unknown canonical parent:' parent)
        end
        parents[a] = codes
        labels[a] = c
      end
      when kind == 'EMIT' then do
        if id == '' | countstr(tab,line) \= 4 | wordpos(a,inventory) = 0 | words(a) \= 1 | a~strip \== a then
          raise syntax 93.900 array('Invalid EMIT row')
        self~validateSelector(b)
        self~validateSelector(c)
        rules~append(.array~of(a,b,c,self~splitChoices(d)))
      end
      otherwise raise syntax 93.900 array('Unknown accent row:' kind)
    end
  end
  signal off syntax
  signal off notready
  f~close
  if id == '' then raise syntax 93.900 array('Missing accent header')
  /* Every emitted alternative must map back to its underlying canonical
     phone. A many-to-one surface may retain additional possible parents. */
  do rule over rules
    do symbol over rule[4]
      if \self~parentCodes(symbol)~hasItem(rule[1]) then
        raise syntax 93.900 array('EMIT parent mismatch:' symbol rule[1])
    end
  end
  return

closeOnError:
  f~close
  raise propagate

::method splitChoices private
  use strict arg expression
  if expression == '' | words(expression) \= 1 | expression~strip \== expression | left(expression,1) == '|' | right(expression,1) == '|' | pos('||',expression) > 0 then
    raise syntax 93.900 array('Invalid allophone alternatives')
  answer = .array~new
  do while expression \== ''
    parse var expression symbol '|' expression
    if answer~hasItem(symbol) then raise syntax 93.900 array('Duplicate alternative:' symbol)
    answer~append(symbol)
  end
  return answer

::method validateSelector private
  expose inventory
  use strict arg selector
  if selector == '*' | selector == '#' then return
  do phone over self~splitChoices(selector)
    if wordpos(phone,inventory) = 0 then raise syntax 93.900 array('Unknown context phoneme:' phone)
  end

::method parentCodes
  expose inventory parents
  use strict arg symbol
  if wordpos(symbol,inventory) > 0 & words(symbol) = 1 & symbol~strip == symbol then return .array~of(symbol)
  if \parents~hasIndex(symbol) then raise syntax 93.900 array('Unadmitted allophone:' symbol)
  return parents[symbol]~copy

::method display
  expose labels
  use strict arg symbol
  self~parentCodes(symbol)
  if labels~hasIndex(symbol) then return labels[symbol]
  return symbol

::method canonicalise
  /* One canonical alternative set per supplied allophone slot. No deletion,
     insertion, guessed segmentation or loss of many-to-one ambiguity. */
  use strict arg evidence
  resultText = ''
  evidence = evidence~space
  do i = 1 to words(evidence)
    tokens = self~splitChoices(word(evidence,i))
    codes = .array~new
    do token over tokens
      do parent over self~parentCodes(token)
        if \codes~hasItem(parent) then codes~append(parent)
      end
    end
    resultText = (resultText codes~toString('L','|'))~space
  end
  return resultText

::method selectorMatches private
  use strict arg selector,phone
  if selector == '*' then return .true
  if selector == '#' then return phone == '#'
  return wordpos(phone,translate(selector,' ','|')) > 0

::method realisePhone
  expose inventory rules
  use strict arg phone,leftPhone='#',rightPhone='#'
  if wordpos(phone,inventory) = 0 | words(phone) \= 1 | phone~strip \== phone then
    raise syntax 93.900 array('Expected canonical phoneme')
  if leftPhone \== '#' then do
    if wordpos(leftPhone,inventory) = 0 | words(leftPhone) \= 1 | leftPhone~strip \== leftPhone then raise syntax 93.900 array('Invalid left context')
  end
  if rightPhone \== '#' then do
    if wordpos(rightPhone,inventory) = 0 | words(rightPhone) \= 1 | rightPhone~strip \== rightPhone then raise syntax 93.900 array('Invalid right context')
  end
  do rule over rules
    if rule[1] \== phone then iterate
    if \self~selectorMatches(rule[2],leftPhone) then iterate
    if \self~selectorMatches(rule[3],rightPhone) then iterate
    return rule[4]~copy
  end
  return .array~of(phone)

::method realise
  use strict arg pronunciation
  pronunciation = pronunciation~space
  resultText = ''
  n = words(pronunciation)
  do i = 1 to n
    phone = word(pronunciation,i)
    previous = '#'
    following = '#'
    if i > 1 then previous = word(pronunciation,i-1)
    if i < n then following = word(pronunciation,i+1)
    choices = self~realisePhone(phone,previous,following)
    resultText = (resultText choices~toString('L','|'))~space
  end
  return resultText

::class PhonomPronunciation public
::attribute word get
::attribute phonemes get
::attribute allophones get
::attribute accent get
::method init
  expose word phonemes allophones accent
  use strict arg word,phonemes,allophones,accent
::method string
  expose allophones
  return allophones
