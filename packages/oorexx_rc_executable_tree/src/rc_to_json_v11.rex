/* Windows resource script (.rc) to JSON, ooRexx 5.3.0. v8
   Semantic subset with original source retained; simple integer #define expansion (not a complete C preprocessor).
   Usage: rexx rc_to_json_v11.rex input.rc output.json */
parse arg inFile outFile
if inFile = '' | outFile = '' then do
  say 'Usage: rexx rc_to_json_v11.rex input.rc output.json'
  exit 2
end
if stream(inFile, 'c', 'query exists') = '' then do
  say 'File not found:' inFile
  exit 2
end
root = .directory~new
root['format'] = 'windows-rc-json-v11'
root['languageDeclarations'] = .array~new
root['unresolvedIncludes'] = .array~new
root['source'] = inFile
root['resources'] = .array~new
root['directives'] = .array~new
root['unclassified'] = .array~new
root['lines'] = .array~new
root['symbols'] = .directory~new
root['diagnostics'] = .array~new
root['inactiveLines'] = .array~new
root['conditionalDirectives'] = .array~new
conditions = .array~new
active = .true
stack = .array~new
current = .nil
pending = .nil
source = .stream~new(inFile)
source~open('read')
lineNo = 0
blockComment = .false

do while source~lines > 0
  raw = source~linein
  lineNo = lineNo + 1
  root['lines']~append(raw)
  s = strip(raw)
  if s = '' then iterate
  if blockComment then do
    if pos('*/', s) > 0 then blockComment = .false
    iterate
  end
  if left(s, 2) = '/*' then do
    if pos('*/', s) = 0 then blockComment = .true
    iterate
  end
  if left(s, 2) = '//' then iterate
  if left(s, 1) = '#' then do
    parse var s command name value
    command = translate(command)
    if wordpos(command, '#IFDEF #IFNDEF #IF #ELIF #ELSE #ENDIF') > 0 then do
      c = makeEntry('conditional',raw,lineNo)
      c['activeBefore'] = active
      if command = '#IFDEF' | command = '#IFNDEF' | command = '#IF' then do
        frame = .directory~new
        frame['parentActive'] = active
        frame['elseSeen'] = .false
        expression = strip(substr(s, length(command)+1))
        choice = ppCondition(command, expression, root['symbols'])
        if choice == .nil then do
          say 'Unsupported preprocessor condition at line' lineNo ':' s
          exit 4
        end
        frame['taken'] = choice
        conditions~append(frame)
        active = active & choice
      end
      else do
        if conditions~items = 0 then do
          say 'Orphan preprocessor directive at line' lineNo
          exit 4
        end
        frame = conditions[conditions~items]
        if command = '#ENDIF' then do
          active = frame['parentActive']
          conditions~remove(conditions~items)
        end
        else if command = '#ELSE' then do
          if frame['elseSeen'] then exit 4
          frame['elseSeen'] = .true
          active = frame['parentActive'] & \frame['taken']
          frame['taken'] = .true
        end
        else do
          if frame['elseSeen'] then exit 4
          expression = strip(substr(s,length(command)+1))
          choice = ppCondition('#IF',expression,root['symbols'])
          if choice == .nil then exit 4
          active = frame['parentActive'] & \frame['taken'] & choice
          if choice then frame['taken'] = .true
        end
      end
      c['activeAfter'] = active
      root['conditionalDirectives']~append(c)
      iterate
    end
    if \active then do
      root['inactiveLines']~append(makeEntry('inactive',raw,lineNo))
      iterate
    end
    d = makeEntry('directive', raw, lineNo)
    root['directives']~append(d)
    if translate(word(s,1)) = '#INCLUDE' then do
      target = strip(substr(s,9))
      if left(target,1) = '"' & right(target,1) = '"' then do
        filename = substr(target,2,length(target)-2)
        basePath = filespec('P',inFile)
        candidate = basePath||filename
        if pos('/',filename) = 0 & pos('\\',filename) = 0 & stream(candidate,'c','query exists') <> '' then do
          call importHeaderDefines candidate, root['symbols']
        end
        else root['unresolvedIncludes']~append(target)
      end
      else root['unresolvedIncludes']~append(target)
    end
    parse var s command name value
    if translate(command) = '#DEFINE' & name <> '' then do
      if pos('(', name) = 0 then root['symbols'][name] = strip(value)
    end
    if translate(command) = '#UNDEF' & name <> '' then do
      if root['symbols']~hasIndex(name) then root['symbols']~remove(name)
    end
    iterate
  end
  if \active then do
    root['inactiveLines']~append(makeEntry('inactive',raw,lineNo))
    iterate
  end
  up = translate(s)
  if stack~items = 0 & word(s,1)~translate = 'LANGUAGE' then do
    lang = makeEntry('language',raw,lineNo)
    lang['expression'] = strip(substr(s,9))
    root['languageDeclarations']~append(lang)
    iterate
  end
  if up = 'BEGIN' | s = '{' then do
    if pending == .nil then do
      if stack~items = 0 then do
        say 'Orphan BEGIN at line' lineNo
        exit 3
      end
      pending = .directory~new
      pending['kind'] = 'anonymous'
      pending['line'] = lineNo
      pending['raw'] = ''
      pending['entries'] = .array~new
    end
    if pending['entries'] == .nil then pending['entries'] = .array~new
    pending['opener'] = s
    if stack~items = 0 then root['resources']~append(pending)
    else do
      parent = stack[stack~items]
      parent['entries']~append(pending)
    end
    stack~append(pending)
    pending = .nil
    iterate
  end
  if up = 'END' | s = '}' then do
    if stack~items = 0 then do
      say 'Orphan END at line' lineNo
      exit 3
    end
    if pending \== .nil then do
      stack[stack~items]['entries']~append(pending)
      pending = .nil
    end
    node = stack[stack~items]
    node['closer'] = s
    node['endLine'] = lineNo
    stack~remove(stack~items)
    iterate
  end
  if stack~items = 0 & pending \== .nil then do
    if pending['kind'] = 'resource' & wordpos(pending['type'], 'DIALOG DIALOGEX VERSIONINFO') > 0 then do
      parse var s lead remainder
      propertyNames = 'STYLE EXSTYLE CAPTION FONT CLASS MENU LANGUAGE CHARACTERISTICS VERSION FILEVERSION PRODUCTVERSION FILEFLAGSMASK FILEFLAGS FILEOS FILETYPE FILESUBTYPE'
      if wordpos(translate(lead), propertyNames) > 0 then do
        pending['entries']~append(parseBody(s, lineNo, pending))
        iterate
      end
    end
  end
  if stack~items > 0 then do
    if pending \== .nil then do
      stack[stack~items]['entries']~append(pending)
      pending = .nil
    end
    parent = stack[stack~items]
    entry = parseBody(s, lineNo, parent)
    if entry['kind'] = 'versionBlock' then do
      pending = entry
    end
    else if entry['kind'] = 'menuItem' & entry['itemType'] = 'POPUP' then do
      entry['entries'] = .array~new
      pending = entry
    end
    else parent['entries']~append(entry)
    iterate
  end
  if pending \== .nil then do
    if pending['kind'] = 'resource' then root['resources']~append(pending)
    else root['unclassified']~append(pending)
    pending = .nil
  end
  pending = parseHeader(s, lineNo)
end
source~close
if conditions~items > 0 then do
  say 'Unterminated preprocessor conditional:' conditions~items
  exit 4
end
if stack~items <> 0 then do
  say 'Unclosed resource block(s):' stack~items
  exit 3
end
if pending \== .nil then do
  if pending['kind'] = 'resource' then root['resources']~append(pending)
  else root['unclassified']~append(pending)
end
/* Semantic symbol projections are additive: raw strings always survive. */
do i = 1 to root['resources']~items
  r = root['resources'][i]
  if r['id'] <> '' then r['resolvedId'] = resolveSymbol(r['id'], root['symbols'])
  if r['entries'] \== .nil then call resolveEntries r['entries'], root['symbols']
end
.json~toJsonFile(outFile, root, .true)
say 'Wrote' outFile 'with' root['resources']~items 'resources.'
exit 0

::routine ppCondition
  use arg directive, expr, symbols
  expr = strip(expr)
  if directive = '#IFDEF' then return symbols~hasIndex(expr)
  if directive = '#IFNDEF' then return \symbols~hasIndex(expr)
  if expr = '0' then return .false
  if expr = '1' then return .true
  if left(expr,8) = 'defined(' & right(expr,1) = ')' then do
    name = strip(substr(expr,9,length(expr)-9))
    return symbols~hasIndex(name)
  end
  if left(expr,9) = '!defined(' & right(expr,1) = ')' then do
    name = strip(substr(expr,10,length(expr)-10))
    return \symbols~hasIndex(name)
  end
  if symbols~hasIndex(expr) then do
    value = resolveSymbol(expr,symbols)
    if value = '0' then return .false
    if value = '1' then return .true
  end
  return .nil

::routine importHeaderDefines
  use arg header, symbols
  streamObj = .stream~new(header)
  streamObj~open('read')
  do while streamObj~lines > 0
    sourceLine = strip(streamObj~linein)
    if translate(word(sourceLine,1)) <> '#DEFINE' then iterate
    parse var sourceLine command name value
    if name = '' | pos('(',name) > 0 then iterate
    symbols[name] = strip(value)
  end
  streamObj~close

::routine resolveSymbol
  use arg value, symbols
  candidate = strip(value)
  /* Follow plain object-like symbolic aliases only, with a bounded chain. */
  visited = .directory~new
  do 128
    if symbols~hasIndex(candidate) = .false then leave
    if visited~hasIndex(candidate) then return value
    visited[candidate] = 1
    next = strip(symbols[candidate])
    if next = candidate then leave
    candidate = next
  end
  return candidate

::routine resolveEntries
  use arg entries, symbols
  do j = 1 to entries~items
    e = entries[j]
    if e['id'] \== .nil then e['resolvedId'] = resolveSymbol(e['id'], symbols)
    if e['kind'] = 'control' then do
      args = e['arguments']
      if e['controlType'] = 'CONTROL' & args~items >= 3 then do
        e['windowClass'] = args[3]
        if args~items >= 4 then e['styleExpression'] = args[4]
      end
      if args~items > 0 then do
        k = 1
        if wordpos(e['controlType'], 'EDITTEXT COMBOBOX LISTBOX SCROLLBAR') = 0 then k = 2
        if args~items >= k then e['resolvedControlId'] = resolveSymbol(args[k], symbols)
      end
    end
    if e['kind'] = 'menuItem' then do
      args = e['arguments']
      if e['itemType'] = 'MENUITEM' & args~items >= 2 then e['resolvedCommandId'] = resolveSymbol(args[2], symbols)
    end
    if e['entries'] \== .nil then call resolveEntries e['entries'], symbols
  end

::routine makeEntry
  use arg kind, raw, number
  x = .directory~new
  x['kind'] = kind
  x['raw'] = raw
  x['line'] = number
  return x

::routine parseHeader
  use arg s, number
  x = makeEntry('unclassified', s, number)
  parse var s name type rest
  up = translate(type)
  if translate(name) = 'CREATEPROCESS_MANIFEST_RESOURCE_ID' & up = 'RT_MANIFEST' then do
    x['kind'] = 'resource'
    x['id'] = name
    x['type'] = 'RT_MANIFEST'
    x['parameters'] = strip(rest)
    x['entries'] = .array~new
    return x
  end
  types = 'DIALOG DIALOGEX MENU MENUEX ACCELERATORS STRINGTABLE VERSIONINFO RCDATA BITMAP ICON CURSOR HTML MANIFEST MESSAGETABLE TOOLBAR FONT FONTDIR DLGINIT DESIGNINFO'
  if wordpos(up, types) > 0 then do
    x['kind'] = 'resource'
    x['id'] = name
    x['type'] = up
    x['parameters'] = strip(rest)
    x['entries'] = .array~new
  end
  else if translate(name) = 'BLOCK' then do
    x['kind'] = 'versionBlock'
    x['name'] = type
    x['entries'] = .array~new
  end
  else if translate(name) = 'STRINGTABLE' then do
    x['kind'] = 'resource'
    x['id'] = ''
    x['type'] = 'STRINGTABLE'
    x['parameters'] = strip(type rest)
    x['entries'] = .array~new
  end
  return x

::routine parseBody
  use arg s, number, parent
  x = makeEntry('statement', s, number)
  parse var s keyword rest
  up = translate(keyword)
  typ = parent['type']
  if typ == .nil then typ = 'MENU'
  if up = 'BLOCK' then do
    x['kind'] = 'versionBlock'
    x['name'] = strip(rest)
    x['entries'] = .array~new
  end
  else if typ = 'DIALOG' | typ = 'DIALOGEX' then do
    if wordpos(up, 'STYLE EXSTYLE CAPTION FONT CLASS MENU LANGUAGE CHARACTERISTICS VERSION') > 0 then do
      x['kind'] = 'property'
      x['name'] = up
      x['value'] = strip(rest)
    end
    else if wordpos(up, 'CONTROL PUSHBUTTON DEFPUSHBUTTON CHECKBOX AUTOCHECKBOX RADIOBUTTON AUTORADIOBUTTON GROUPBOX LTEXT CTEXT RTEXT EDITTEXT COMBOBOX LISTBOX SCROLLBAR ICON STATE3 AUTO3STATE USERBUTTON') > 0 then do
      x['kind'] = 'control'
      x['controlType'] = up
      x['arguments'] = splitCsv(strip(rest))
    end
  end
  else if typ = 'STRINGTABLE' then do
    x['kind'] = 'string'
    x['id'] = keyword
    x['value'] = strip(rest)
  end
  else if typ = 'MENU' | typ = 'MENUEX' then do
    if wordpos(up, 'MENUITEM POPUP') > 0 then do
      x['kind'] = 'menuItem'
      x['itemType'] = up
      x['arguments'] = splitCsv(strip(rest))
      if up = 'MENUITEM' & translate(strip(rest)) = 'SEPARATOR' then x['separator'] = .true
    end
  end
  else if up = 'VALUE' then do
    x['kind'] = 'versionValue'
    x['arguments'] = splitCsv(strip(rest))
  end
  else if typ = 'ACCELERATORS' then do
    x['kind'] = 'accelerator'
    x['arguments'] = splitCsv(s)
  end
  return x

::routine splitCsv
  use arg s
  a = .array~new
  part = ''
  quote = .false
  i = 1
  do while i <= length(s)
    c = substr(s,i,1)
    if c = '"' then do
      if quote & substr(s,i+1,1) = '"' then do
        part = part || '""'
        i = i + 2
        iterate
      end
      quote = \quote
    end
    if c = ',' & \quote then do
      a~append(strip(part))
      part = ''
    end
    else part = part || c
    i = i + 1
  end
  a~append(strip(part))
  return a

::requires 'json.cls'