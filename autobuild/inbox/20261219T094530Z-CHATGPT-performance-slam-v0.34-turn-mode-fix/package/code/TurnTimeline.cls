/* Explicit caller-owned roles; no speaker inference from facial motion. */
::class TurnTimeline public
::attribute slots get
::method init
  expose slots
  use strict arg manifest,duration
  if manifest["schema"]\=="performance-slam.turn-timeline/1" | manifest["durationMs"]<>duration then raise syntax 88.900 array("Turn timeline schema/duration mismatch")
  if \duration~datatype("W") | duration<=0 | duration//40<>0 then raise syntax 88.900 array("Expected 25fps clock")
  slots=manifest["turns"]
  if \slots~isA(.Array) then raise syntax 88.900 array("Missing turn array")
  edge=0
  do s over slots
    if \s~isA(.Directory) then raise syntax 88.900 array("Invalid slot")
    a=s["startMs"];b=s["endMs"];role=s["role"]
    if a==.nil | b==.nil | role==.nil then raise syntax 88.900 array("Missing turn field")
    if \a~datatype("W") | \b~datatype("W") then raise syntax 88.900 array("Noninteger turn boundary")
    if a<>edge | b<=a | b>duration | a//40<>0 | b//40<>0 then raise syntax 88.900 array("Incomplete or overlapping turn timeline")
    if wordpos(role,"self other overlap silence uncertain")=0 | words(role)<>1 then raise syntax 88.900 array("Unknown turn role")
    edge=b
  end
  if edge<>duration then raise syntax 88.900 array("Incomplete turn timeline")
  return
::method roleAt
  expose slots
  use strict arg t
  if \t~datatype("W") | t<0 then raise syntax 88.900 array("Invalid turn clock")
  lo=1;hi=slots~items
  do while lo<=hi
    mid=trunc((lo+hi)/2);s=slots[mid]
    if t<s["startMs"] then hi=mid-1
    else if t>=s["endMs"] then lo=mid+1
    else return s["role"]
  end
  raise syntax 88.900 array("Out-of-range turn clock")
