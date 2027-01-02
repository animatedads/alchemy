/* SteelCageDotNet.cls - the CIL chip as the processor of a Windows machine of Steel Cage.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * oorexx_steel_cage_machines (0.1-dev25, lane steel-cage-machines) gave its Windows machines a program door: a file typed
 * by its path goes to machine~world~programs, a WinProgramDoor.  Without a processor nothing runs.  This is a processor:
 * a program for .NET is read by CilImage and run on the CIL chip.
 *
 *   machine~world~programs = .WinDotNetDoor~new        (or: pc~programs = .WinDotNetDoor~new)
 *   PS> C:\tools\app.exe one two
 *
 * What comes back, as the door asks (REQ-00017313):
 *   what the program wrote, a line an element, down the pipeline;
 *   its exit code in $LASTEXITCODE and $?;
 *   for an exception that no handler takes: what it wrote before, the first line the .NET runtime writes for it on the
 *   error stream of the shell, and the exit code -532462766 (0xE0434352), which is what Windows gives such a process.
 * What it hands on to the door above it, so that the person gets the plain refusal: a program that is not .NET, a library.
 * What it refuses itself: a .NET program that needs something this chip does not model.  The refusal names it.
 *
 * This file needs PsShell.cls of oorexx_steel_cage_machines on REXX_PATH.  Nothing else in this package needs it.
 * Not there: standard input (the door has none), the lines of a stack trace behind the first line of an exception.
 */
::requires "PsShell.cls"
::requires "DotNetMachines.cls"
::options digits 45

::class WinDotNetDoor public subclass WinProgramDoor
::constant module_version "0.1-dev35"
::constant module_lastChanged "2026-12-30"
::attribute limit                          /* instructions a program may run before it is stopped */
::attribute sqlServers                     /* the database servers a program here reaches (dev16), or .nil */
::method init
  expose limit sqlServers
  limit=5000000
  sqlServers=.nil
::method binary
  expose limit sqlServers
  use strict arg shell,path,node,words,info
  if \info["dotnet"] | info["library"] then return self~binary:super(shell,path,node,words,info)
  folder=.nil; if shell~hasMethod("cwd") then if shell~cwd~isA(.String) then folder=shell~cwd      /* a program here finds itself on Windows (dev32) */
  variables=.nil                                /* those of the shell, and a copy: a program does not change what started it (dev35; lane steel-cage-machines, REQ-00018977) */
  if shell~hasMethod("env") then variables=shell~env
  else if shell~hasMethod("pc") then if shell~pc~hasMethod("env") then variables=shell~pc~env
  if variables~isA(.Directory) then do; variables=variables~copy; variables~remove("__DELAYED"); end; else variables=.nil
  signal on syntax name unread
  r=.DotNetMachines~runProgram(node["data"],words,"",limit,path,.nil,.nil,sqlServers,.nil,"windows",folder,variables)
  signal off syntax
  lines=r["output"]~changeStr("0D0A"x,"0A"x)~makearray
  select
    when r["status"]=="RETURNED" | r["status"]=="EXITED" then shell~exitOf(r["exitCode"])
    when r["exception"]\=="" then do
      shell~fail(r["stderr"])
      shell~exitOf(-532462766)
    end
    when r["status"]=="STEP_LIMIT" then shell~nm("running" path "to its end: it was stopped after" limit "instructions of CIL, which")
    otherwise shell~nm("running" path "on the CIL chip:" r["fault"]~string". This")
  end
  return lines
unread:
  co=condition("O"); f=faultFrom(co)
  shell~nm("running" path": it cannot be read as a .NET assembly ("f~string"). This")
