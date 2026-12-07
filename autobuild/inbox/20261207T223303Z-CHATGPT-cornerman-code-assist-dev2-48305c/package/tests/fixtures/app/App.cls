::class Driver public
::method launch
  -- @SOURCE-REQUIRES Core.Base.act#CLASS AT_LEAST 1
  -- @SOURCE-DATA READ Core.Usage
  x=.Base~new
  a=.Base~act(1)
  b=.Child~act(2)
  c=.Other~act
  return x~act(3)
::method forward
  return self~launch
::method loop
  return self~forward
::method cycle
  return self~cycle
