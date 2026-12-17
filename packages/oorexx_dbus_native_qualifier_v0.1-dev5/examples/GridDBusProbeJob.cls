/* A real Grid emulator job contract, testing the native routine inside an MI.
   Supports init(data,rows), steps, zero, add, compute(k), report(v).
   The native extension is a test fixture, not original dbusoorexx. */
::class GridDBusProbeJob public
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
  probe=.DBusNativeQualification~new
  if probe~marker \== 'DBUS_NATIVE_ABI_V0_1_OK' then raise syntax 93.900 array('NATIVE_ABI_MISMATCH')
  if probe~sessionBusListNames \== 'DBUS_METHOD_REPLY' then raise syntax 93.900 array('PRIVATE_BUS_METHOD_FAILED')
  t=0
  do i=(k-1)*rows+1 to min(k*rows, values~items)
    t+=values[i]
  end
  return t
::method report
  use strict arg v
  return 'bus-ok='v
::requires 'DBusNativeQualification.cls'
