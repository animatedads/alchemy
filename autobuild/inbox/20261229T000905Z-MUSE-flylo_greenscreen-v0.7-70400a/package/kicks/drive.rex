/* drive.rex WORK STATE DECK... */
numeric digits 20
parse arg work state rest
root="/home/hatch/workspace/os3xx-overlays/alchemy/alchemyos3xx"
vol="/home/hatch/workspace/os3xx-overlays/TK5/mvs-tk5/dasd"
emu="/home/hatch/workspace/os3xx-overlays/alchemy/packages/ibm_4361_oorexx_v0.4-dev17"
b=.AosBuild~new(root,vol,work,emu)
b~useCard(work"/jobcard.txt")
b~load(state)
do while rest\=""
  parse var rest deck rest
  if deck="TABLES" then call tables b
  else if deck="SCREEN" then call screen b,work
  else do
    lines=.stream~new(deck)~arrayin
    say "=== DECK" deck lines~items "cards"
    call submitdeck b,deck,lines
  end
end
b~save("flylo.state")
say "SAVED flylo.state"
exit
submitdeck:
  use arg b,deck,lines
  signal on syntax name deckfail
  out=b~submit("FLYKJOB",lines,9000,8)
  signal off syntax
  say out
  return
deckfail:
  say "DECK FAILED" deck condition("O")~message
  return

tables:
  use arg b
  do spec over .array~of("KIKPCT1$ FLYL", "KIKPPT1$ FLYKICK")
    parse var spec member what
    t=b~member("HERC01.KICKSSYS.V1R5M0.INSTLIB",member)
    /* drop JOB card */
    do while t~items>0
      l=t[1]; t~delete(1); if l~word(2)="JOB" then leave
    end
    if what="FLYL" then entry="         KIKPCT TYPE=ENTRY,TRANSID=FLYL,PROGRAM=FLYKICK"
    else entry="         KIKPPT TYPE=ENTRY,PROGRAM=FLYKICK,PGMLANG=CMDLVL"
    out=.array~new; done=.false
    do l over t
      if \done & l~pos("TYPE=FINAL")>0 then do
        out~append(entry)
        if what="FLYKICK" then out~append("         KIKPPT TYPE=ENTRY,PROGRAM=FLYKMAP,USAGE=MAP")
        done=.true
      end
      out~append(l)
    end
    say "=== TABLE" member "entry added" done
    call submitdeck b,member,out
  end
  return
screen:
  use arg b,work
  c=b~card~toString("L"," "); parse var c "USER=" user "," ; parse var c "PASSWORD=" word .; user=user~word(1); parse var word word ","
  m=b~machine; m~connection("00C2")~switchOn; d=m~channels~device("00C2"); p=d~panel; b~go(5); d~press("CLEAR")
  say "logon screen" b~see(p,"Logon ===>")
  p~typeHere(user); d~press("ENTER"); say "password" b~see(p,"PASSWORD")
  p~typeHere(word); d~press("ENTER")
  call ready b,d
  p~typeHere("EXEC 'HERC01.KICKSSYS.V1R5M0.CLIST(KICKS)'"); d~press("ENTER")
  do 40 until p~has("Mike Noel")
    if \b~see(p,.array~of("***","Mike Noel"),120) then leave
    if p~has("***") then do; d~press("ENTER"); b~go(20); end
  end
  say "kicks screen" p~has("Mike Noel")
  call snap p,"kicks-goodmorning"
  do 9 while p~has("Mike Noel"); b~see(p,"nothing",5); d~press("CLEAR"); b~see(p,"Mike Noel",20); end
  p~typeHere("FLYL"); d~press("ENTER")
  say "menu" b~see(p,"FlyLo Main Menu",60)
  call snap p,"menu"
  say "type opt" p~type(4,26,"11"); say "type seat" p~type(9,26,"1D"); d~press("ENTER")
  say "detail" b~see(p,"Alfie Henderson",60)
  call snap p,"passenger-detail-1d"
  d~press("PF12"); say "back to menu" b~see(p,"FlyLo Main Menu",60)
  call snap p,"menu-return"
  d~press("PF3"); b~go(20); call snap p,"ended"
  d~press("CLEAR"); b~go(10); p~typeHere("KSSF"); d~press("ENTER")
  call ready b,d
  say "SCREEN DONE"
  return
snap:
  use arg p,name
  dir="/home/hatch/workspace/flylo-greenscreen-os4/kicks/screens"
  call SysMkDir dir
  f=.stream~new(dir"/"name".txt"); f~open("write replace"); f~arrayout(p~rows); f~close
  say "---" name; do l over p~rows; say "|"l; end
  return
ready:
  use arg b,d; p=d~panel
  do 30
    if \b~see(p,.array~of("READY","***","Option ==","Command ==","===>"),90) then return .false
    if p~has("READY") then return .true
    if p~has("***") then d~press("ENTER"); else d~press("PF3")
    b~see(p,"nothing",2)
  end
  return .false
::requires "AosBuild.cls"
