/* Test-only consumer of the published Grid job protocol.
 * Architecture Tom Dyer. Implementation ChatGPT. No application authorization logic here. */
::class RFAuthEstateJob public
::attribute context
::method init
  expose rows values
  use strict arg data, rows
  values = .array~new
  do line over data~makeArray("0a"x)
    if line~strip == "" then iterate
    if line~strip \== "1" then raise syntax 88.900 array("Unexpected fixture row")
    values~append(1)
  end
::method steps
  expose rows values
  return (values~items + rows - 1) % rows
::method zero
  return 0
::method add
  use strict arg a,b
  return a+b
::method compute
  expose rows values
  use strict arg k
  if self~context == .nil then raise syntax 88.900 array("MI context missing")
  if self~context["ZONE"] \== "UK" then raise syntax 88.900 array("Fixture placed outside UK")
  n = 0
  do i = (k-1)*rows+1 to min(k*rows,values~items)
    if rfEstateRun() \== 1 then raise syntax 88.900 array("Zonal suite failed")
    n += 1
  end
  return n
::method report
  use strict arg total
  return "sum="total
::requires "RFAuthEstateFixture.cls"
