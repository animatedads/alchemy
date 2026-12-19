/* Execute the original native version routine within a Grid MI. */
::class ConnectorJob public
::method init
  expose values rows
  use strict arg data, rows
  values=.array~new
  do line over data~makeArray('0a'x)
    line=line~strip
    if line=='' then iterate
    if \line~datatype('W') then raise syntax 93.900 array('NONINTEGER_INPUT')
    values~append(line+0)
  end
::method steps
  expose values rows
  return (values~items+rows-1)%rows
::method zero
  return 0
::method add
  use strict arg a,b
  return a+b
::method compute
  expose values rows
  use strict arg k
  v=DBusVersion()
  if pos('library dbusoorexx=',v)=0 | pos('runtime dbus=',v)=0 then
    raise syntax 93.900 array('NATIVE_VERSION_MISSING')
  t=0
  do i=(k-1)*rows+1 to min(k*rows, values~items)
    t+=values[i]
  end
  return t
::method report
  use strict arg v
  return 'connector-ok='v
::requires 'dbus.cls'
