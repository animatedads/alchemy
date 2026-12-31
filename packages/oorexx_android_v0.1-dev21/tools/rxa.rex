#!/usr/bin/env rexx
/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* rxa.rex: pack, list, check and unpack .rxa applications (RXA.md).          */
/*   rexx rxa.rex pack DIRECTORY FILE.rxa                                     */
/*   rexx rxa.rex list FILE.rxa                                               */
/*   rexx rxa.rex check FILE.rxa                                              */
/*   rexx rxa.rex unpack FILE.rxa DIRECTORY   (installs under DIRECTORY/NAME) */
/* Uses the system's zip and unzip.  Each step is said as it is done.         */
/* Exit code: 0, or 1 when something is wrong (said on the last lines).       */
parse arg verb first second .
/* the classes this tool uses are beside it, or in the package's assets/rexx, or on REXX_PATH */
parse source . . toolSelf
toolHome = filespec('location', toolSelf)
do toolLibrary over .array~of('rxa.cls', 'winnames.cls')
  toolFound = toolLibrary
  if SysIsFile(toolHome || toolLibrary) then toolFound = toolHome || toolLibrary
  else if SysIsFile(toolHome'../assets/rexx/'toolLibrary) then toolFound = toolHome'../assets/rexx/'toolLibrary
  .context~package~loadPackage(toolFound)
end
maxFiles = 5000
maxBytes = 200 * 1024 * 1024
select case verb~lower
  when 'pack' then return pack(first, second)
  when 'list' then return list(first)
  when 'check' then return check(first)
  when 'unpack' then return unpack(first, second)
  otherwise
    say 'usage: rxa.rex pack DIRECTORY FILE.rxa | list FILE.rxa | check FILE.rxa | unpack FILE.rxa DIRECTORY'
    return 1
end

pack: procedure
  use arg packDirectory, packFile
  packManifest = .RxaManifest~fromFile(packDirectory'/RXA-INF/MANIFEST')
  packProblems = packManifest~problems
  if \SysIsFile(packDirectory'/'packManifest~main) & packManifest~main \== '' then packProblems~append('Main ('packManifest~main') is not in' packDirectory)
  if packProblems~items > 0 then return refuse(packDirectory'/RXA-INF/MANIFEST', packProblems)
  say 'rxa: packing' packManifest~name packManifest~version 'from' packDirectory
  packTarget = qualify(packFile)
  call SysFileDelete packTarget
  packLines = .array~new
  /* the manifest first, as in a jar, then everything else */
  address system 'cd' quoted(packDirectory) '&& zip -q -X' quoted(packTarget) 'RXA-INF/MANIFEST && zip -q -X -r' quoted(packTarget) '. -x RXA-INF/MANIFEST' with output using (packLines) error using (packLines)
  if rc \== 0 then return refuse(packFile, packLines)
  say 'rxa: wrote' packTarget '('stream(packTarget, 'c', 'query size') 'bytes)'
  return check(packTarget)

list: procedure
  use arg listFile
  listLines = .array~new
  address system 'unzip -Z1' quoted(listFile) with output using (listLines) error using (listLines)
  if rc \== 0 then return refuse(listFile, listLines)
  do listName over listLines
    say listName
  end
  return 0

/* the checks an installer makes: entry names, counts, sizes, the manifest */
check: procedure expose maxFiles maxBytes
  use arg checkFile
  checkProblems = .array~new
  checkNames = .array~new
  address system 'unzip -Z1' quoted(checkFile) with output using (checkNames) error using (checkNames)
  if rc \== 0 then return refuse(checkFile, checkNames)
  checkCount = 0
  checkHasManifest = .false
  do checkName over checkNames
    if checkName~right(1) == '/' then iterate
    checkCount = checkCount + 1
    if checkName == 'RXA-INF/MANIFEST' then checkHasManifest = .true
    if \safeEntry(checkName) then checkProblems~append('the entry "'checkName'" is absolute or has a ".." part')
  end
  if checkCount > maxFiles then checkProblems~append('more than' maxFiles 'files ('checkCount')')
  if \checkHasManifest then checkProblems~append('RXA-INF/MANIFEST is missing')
  checkTotals = .array~new
  address system 'unzip -Zt' quoted(checkFile) with output using (checkTotals)
  checkBytes = 0
  if checkTotals~items > 0 then parse value checkTotals[checkTotals~items] with . 'files,' checkBytes 'bytes uncompressed'
  checkBytes = checkBytes~strip
  if checkBytes~datatype('W') then do
    if checkBytes > maxBytes then checkProblems~append('more than' maxBytes 'bytes unpacked ('checkBytes')')
  end
  if checkHasManifest then do
    checkText = .array~new
    address system 'unzip -p' quoted(checkFile) 'RXA-INF/MANIFEST' with output using (checkText)
    checkManifest = .RxaManifest~new(checkText)
    do checkProblem over checkManifest~problems
      checkProblems~append(checkProblem)
    end
    if checkManifest~main \== '' & checkNames~hasItem(checkManifest~main) == .false then checkProblems~append('Main ('checkManifest~main') is not in the archive')
    if checkProblems~items == 0 then say 'rxa:' checkFile 'is good:' checkManifest~name checkManifest~version', main' checkManifest~main',' checkCount 'files,' checkBytes 'bytes'
  end
  if checkProblems~items > 0 then return refuse(checkFile, checkProblems)
  return 0

unpack: procedure expose maxFiles maxBytes
  use arg unpackFile, unpackRoot
  if check(unpackFile) \== 0 then return 1
  unpackText = .array~new
  address system 'unzip -p' quoted(unpackFile) 'RXA-INF/MANIFEST' with output using (unpackText)
  unpackManifest = .RxaManifest~new(unpackText)
  unpackTarget = unpackRoot~strip('T', '/')'/'unpackManifest~name
  unpackLines = .array~new
  address system 'rm -rf' quoted(unpackTarget) '&& mkdir -p' quoted(unpackTarget) '&& unzip -q -o' quoted(unpackFile) '-d' quoted(unpackTarget) with output using (unpackLines) error using (unpackLines)
  if rc \== 0 then return refuse(unpackFile, unpackLines)
  say 'rxa: unpacked to' unpackTarget
  if unpackManifest~wantsWindowsNames then say 'rxa: Windows names:' .WindowsNames~new(unpackTarget)~apply 'added'
  say 'rxa: start' unpackTarget'/'unpackManifest~main 'in' unpackTarget
  return 0

refuse: procedure
  use arg refusedWhat, refusedWhy
  say 'rxa: REFUSED' refusedWhat
  do refusedLine over refusedWhy
    say 'rxa:   ' refusedLine
  end
  return 1

safeEntry: procedure
  use arg entryName
  entryName = entryName~changeStr('\', '/')
  if entryName~left(1) == '/' then return .false
  do entryPart over entryName~makeArray('/')
    if entryPart == '..' then return .false
  end
  return .true

quoted: procedure
  return "'"arg(1)~changeStr("'", "'\''")"'"

