/* Local serial packet-engine comparison, never a socket-throughput claim. */
numeric digits 20
parse arg n
if n="" then n=5000
do mode over .array~of("NSEC","NSEC3")
  stem="fixtures/signed-"||translate(mode,"abcdefghijklmnopqrstuvwxyz","ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  f=.stream~new(stem||".zone");f~open("READ");zone=f~linein
  ordinary=.array~new
  do while f~lines>0
    l=f~linein
    if wordpos(word(l,2),"46 47 48 50 51")=0 then ordinary~append(l)
  end
  f~close
  unsigned=.DnsSnapshot~new(zone,ordinary)
  crypto=.DnsLabCrypto~new
  signed=.DnsSecLabLoader~load(stem||".zone",stem||".key",mode,crypto,1796666400,1796666401)
  pos="43210100000100000000000103777777076578616d706c650474657374000001000100002904d0000080000000"x
  neg="43210100000100000000000103666f6f03626172076578616d706c650474657374000001000100002904d0000080000000"x
  do row over .array~of(.array~of("unsigned-positive",unsigned,left(pos,length(pos)-4)||"00000000"x),.array~of("signed-DO-clear",signed,left(pos,length(pos)-4)||"00000000"x),.array~of("signed-positive",signed,pos),.array~of("unsigned-negative",unsigned,left(neg,length(neg)-4)||"00000000"x),.array~of("signed-negative",signed,neg))
    label=row[1];snap=row[2];q=row[3]
    expected=snap~answer(q)
    if expected==.nil then exit 1
    do i=1 to 100;r=snap~answer(q);end
    before=crypto~hashes;v=crypto~verifications
    call time "R"
    do i=1 to n;r=snap~answer(q);end
    elapsed=time("E")
    if r\==expected | elapsed<=0 then exit 1
    say mode label n format(n/elapsed,,0) "queries/s" length(r) "bytes" (crypto~hashes-before) "hashes" (crypto~verifications-v) "verifications"
  end
end
::requires "DnsSecLabLoader.cls"
::requires "DnsLabCrypto.cls"
