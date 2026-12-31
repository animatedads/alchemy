/* lib.cls - what the test programs share. No CATCH: Tom wants none.          */
::requires "pac.cls"
::class PacTry public
-- [.true, answer, the PacScript] or [.false, the text of the error]
::method run class
  use strict arg source, url = "http://x/", host = "x", resolver = .nil, seconds = 10
  signal on syntax name failed
  p = .PacScript~new(source, resolver, seconds)
  answer = p~findProxy(url, host)
  return .array~of(.true, answer, p)
failed:                                              -- not hidden: the text goes to the caller
  return .array~of(.false, self~textOf(condition("O")))
-- the text of a pac.cls error, "PAC-...: ..."; another error is marked
::method textOf class
  use strict arg c
  if c~code == 48.7 then return c~additional[1]
  return "NOT A PAC ERROR:" c~code c~message
::class TestResolver public
::method dnsResolveEx
  use strict arg name
  if name == "v6.example" then return .array~of("2001:db8::5", "192.0.2.1")
  if name == "v4.example" then return "10.20.30.40"
  return .nil
::method dnsResolve
  return .nil
::method myIpAddress
  return "10.9.8.7"
::method myIpAddressEx
  return .array~of("10.9.8.7", "fe80::1")
