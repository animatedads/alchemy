/* test_readme.rex MODEL FOLDER - every command line of the README is typed.
   Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 31 Dec 2026.
   MODEL is only used for its folder: each section has a cage of its own. */
numeric digits 20                              /* times have eleven digits */
parse arg model root .
t = .AdTest~new("readme"); call SysMkDir root
folder = model~left(model~lastPos("/"))

/* MODEL | first words of the heading. A heading that is not here: ad. */
homes = .Array~of("adpair|Two controllers as a pair", "adforest|Several domains in one forest", -
   "adbranch|A read-only controller in a branch", "adaudit|Who did that?", "addotnet|A .NET program asks", -
   "adtrust|Two domains and a trust", "adscripts|Which scripts may run", "adpki|Certificates and signed scripts", -
   "adsql|A SQL Server for the people", "adsqlnet|.NET programs that open", "adsql|Passing a login on", "adsql|Protected Users", "adsql|Who sat at this PC?", "adsql|A password that nobody knows", "ad|Who is still here?", "adweb|A web server for the people")

/* "beginning of the line | what is typed before it". The README shows a part
   of a story; these lines are the part that it leaves to the reader. */
before = .Array~of( -
   "DC1: whatif Move-ADObject|DC1: New-ADOrganizationalUnit Desks", -                  /* the OU to move to */
   "DC1: whatif gpme|DC1: New-GPO 'Front desk' | New-GPLink -Target 'OU=Desks,DC=shop,DC=example'", - /* a policy to change */
   "DC1: Get-ADObject -Filter|DC1: Remove-ADUser priya -Confirm:$false", -              /* something to restore */
   'DC1: dsacls "OU=Finance|DC1: New-ADGroup Helpdesk Global', -                       /* a group to grant to */
   "DC2: Get-Content C:|DC1: Remove-ADReplicationSubnet 10.0.20.0/24 -Confirm:$false", - /* a PC without a site */
   "DC2: Get-Content C:|DC1: wait 4h", -                                                  /* the branch hears of it */
   "DC2: Get-Content C:|BRPC: nltest /dsgetdc:shop.example /force", -                  /* and it asks: the log gets a line */
   "DC1: Add-ADGroupMember UG-All|DC1: New-ADGroup UG-All Universal", -
   "DC1: Add-ADDomainControllerPasswordReplicationPolicy|DC1: New-ADGroup Branch-Staff Global", -
   "DC1: Add-ADDomainControllerPasswordReplicationPolicy|DC1: Add-ADGroupMember Branch-Staff ann", -
   "DC1: Get-WinEvent -FilterHashtable|DC1: Set-ADDefaultDomainPasswordPolicy shop.example -LockoutThreshold 3", - /* somebody to lock out */
   "DC1: Get-WinEvent -FilterHashtable|BRPC: logon priya x", -
   "DC1: Get-WinEvent -FilterHashtable|BRPC: logon priya x", -
   "DC1: Get-WinEvent -FilterHashtable|BRPC: logon priya x", -
   "LOG1: sql SELECT|DC1: wait 20m", -                                                 /* the collector has been round */
   "HQPC: Invoke-Command BRPC|HQPC: logon Administrator Lab-Admin-1", -
   "BRPC: Enable-PSRemoting|BRPC: logon Administrator Lab-Admin-1", -
   "BRPC: Add-LocalGroupMember|DC2: New-ADGroup GG-Support Global")                 /* BRPC asks DC2 */

/* "beginning of the line | words that must come": the README shows a refusal */
expect = .Array~of( -
   "DC1: ldifde -i -f C:\finance.ldf|Add error on entry starting on line 1: Already Exists", -      /* they are all still there */
   "HQPC: Invoke-Command BRPC|WinRM cannot complete the operation", -                  /* a PC does not listen yet */
   "HQPC: Get-ExecutionPolicy|MachinePolicy       Undefined", -
   "OLDPC: Get-ExecutionPolicy -List|AllSigned", -
   "HQPC: Invoke-Command -ComputerName SRV1 { sqlcmd|ANONYMOUS LOGON", -                        /* the second hop, before delegation */
   "LOG1: sql SELECT|BRPC", -
   "HQPC: Invoke-WebRequest http://web1/staff/list.htm|401 (Unauthorized)", -          /* nobody said who asks */
   "HQPC: sqlcmd -S 10.0.10.80|from an untrusted domain", -                      /* NTLM, and she is protected */
   "DC2: Get-Content C:|NO_CLIENT_SITE")

heading = ""; section = .nil; typed = 0; skipped = 0; number = 0; cage = .nil
lines = .File~new(folder"../README.md")~absolutePath
st = .Stream~new(lines)
do while st~lines > 0
  l = st~lineIn
  if l~left(3) == "###" then do; heading = l~substr(5)~strip; cage = .nil; iterate; end
  if l~left(3) == "## " then do; heading = ""; cage = .nil; iterate; end
  if l~left(4) \== "    " then iterate
  rest = l~substr(5)
  p = rest~pos(": ")
  if p < 3 then iterate
  machine = rest~left(p - 1)
  if machine~verify(xrange("A", "Z") || xrange("0", "9")) > 0 then iterate
  if standsFor(rest) then do; skipped = skipped + 1; say "not typed:" rest; iterate; end
  if cage == .nil then do
    number = number + 1; name = "ad"
    do h over homes
      parse var h m "|" words
      if heading~abbrev(words) then name = m
    end
    cage = .SteelCage~fromFile(folder || name".cage", root"/" || number)
    say "==" heading "("name")"
  end
  do b over before
    parse var b start "|" prior
    if rest~abbrev(start) then ignore = cage~do(prior)
  end
  want = ""
  do e over expect
    parse var e start "|" words
    if rest~abbrev(start) then want = words
  end
  answer = cage~do(rest); typed = typed + 1
  if want \== "" then t~has(answer, want, rest)
  else t~is(fault(answer), "", rest)
end
st~close
say typed "lines typed," skipped "not typed"
t~is(typed >= 50, 1, "at least 50 lines were typed")
exit t~finish

::routine standsFor
  use strict arg text
  if text~pos("...") > 0 then return 1
  do w over .Array~of("WORD", "NAME", "OLD", "NEW")
    if text~wordPos(w) > 0 then return 1
  end
  return 0

::routine fault
  use strict arg answer
  do s over .Array~of("not modelled here", "is not recognized", "is not known here", "There is no ", -
      "Cannot bind parameter", "A parameter cannot be found", -
      "Cannot find", "No Sid Found", "Access is denied", "Access denied", "Cannot bind argument", "No events were found", -
      "was not found", "is not deleted", "status 8453", "ERROR ", "client credentials")
    if answer~caselessPos(s) > 0 then return answer
  end
  return ""

::requires "SteelCage.cls"
::requires "AdTest.cls"
::requires "src/IdentityDirectory.cls"
