do mode over .array~of("NSEC","NSEC3")
  stem="fixtures/signed-"||translate(mode,"abcdefghijklmnopqrstuvwxyz","ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  crypto=.DnsLabCrypto~new
  s=.DnsSecLabLoader~load(stem||".zone",stem||".key",mode,crypto,1796666400,1796666401)
  say "PASS" mode "verified" crypto~verifications "RRsets" crypto~hashes "compile hashes" "expiry" s~expiry
  q="43210100000100000000000103577757074578616d706c650454657374000001000100002904d0000080000000"x
  b=s~answer(q)
  if b==.nil then exit 1
  if c2d(substr(b,7,2))<>2 then exit 1
  say "PASS signed A response" length(b) "bytes"
  seed=random(0,255,20261207)
  do i=1 to 5000
    size=random(0,150);packet=""
    do j=1 to size;packet||=d2c(random(0,255),1);end
    response=s~answer(packet)
    if response<>.nil then do
      if length(response)<12 | length(response)>1232 then exit 1
      if left(response,2)\==left(packet,2) then exit 1
      if c2d(substr(response,3,2))<32768 then exit 1
    end
  end
  say "PASS" mode "5000 deterministic malformed wire cases"
end
::requires "DnsSecLabLoader.cls"
::requires "DnsLabCrypto.cls"
