/* Local lab loader is deliberately not the production trust boundary. */
::class DnsLabLoader public
::method load class
  use strict arg path, recordLab=.false
  file = .stream~new(path)
  if file~open("READ") \== "READY:" then raise syntax 88.900 array("Cannot open snapshot" path)
  if file~lines = 0 then do
    file~close
    raise syntax 88.900 array("Empty snapshot")
  end
  zone = strip(file~linein)
  records = .array~new
  do while file~lines > 0
    if records~items >= 100000 then do
      file~close
      raise syntax 88.900 array("Snapshot too large")
    end
    records~append(strip(file~linein))
  end
  file~close
  return .DnsSnapshot~new(zone,records,recordLab)
::requires "DnsSnapshot.cls"
