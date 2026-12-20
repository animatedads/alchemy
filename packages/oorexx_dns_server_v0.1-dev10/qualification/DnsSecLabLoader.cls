::class DnsSecLabLoader public
::method load class
  use strict arg fileName,keyName,mode,crypto,low,high
  f=.stream~new(fileName)
  if f~open("READ")\=="READY:" then raise syntax 88.900 array("Signed fixture unavailable")
  zone=strip(f~linein)
  lines=.array~new
  do while f~lines>0
    lines~append(strip(f~linein))
  end
  f~close
  f=.stream~new(keyName)
  if f~open("READ")\=="READY:" then raise syntax 88.900 array("Trusted key unavailable")
  key=x2c(strip(f~linein));f~close
  return .DnsSecSnapshot~new(zone,lines,mode,key,crypto,low,high)
::requires "DnsSecSnapshot.cls"
