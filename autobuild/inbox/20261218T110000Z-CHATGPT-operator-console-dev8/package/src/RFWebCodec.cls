/* Rasen Falcon native form and HTML codec. All strings are UTF-8 bytes.
   No JavaScript, shell, Python, Node or browser-supplied authority. */
::class RFWebCodec public

::method html class
  use strict arg input
  if input==.nil then return ''
  value=input~string
  output=''
  do i=1 to value~length
    ch=value~substr(i,1)
    select
      when ch='&' then output||='&amp;'
      when ch='<' then output||='&lt;'
      when ch='>' then output||='&gt;'
      when ch='"' then output||='&quot;'
      when ch="'" then output||='&#39;'
      otherwise output||=ch
    end
  end
  return output

::method uri class
  use strict arg input
  text=input~string
  safe='abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~'
  out=''
  do i=1 to text~length
    c=text~substr(i,1)
    if safe~pos(c)>0 then out||=c
    else out||='%'||c2x(c)
  end
  return out

::method decode class
  use strict arg input
  value=input~string
  out=''; i=1
  do while i<=value~length
    c=value~substr(i,1)
    select
      when c='+' then out||=' '
      when c='%' then do
        if i+2>value~length then return .nil
        hex=value~substr(i+1,2)~upper
        if hex~verify('0123456789ABCDEF')<>0 then return .nil
        byte=x2c(hex)
        if byte='00'x then return .nil
        out||=byte
        i+=2
      end
      otherwise do
        if c='00'x then return .nil
        out||=c
      end
    end
    i+=1
  end
  return out

::method parse class
  use strict arg input
  if input==.nil then return .nil
  source=input~string
  if source~length>65536 then return .nil
  fields=.directory~new
  if source='' then return fields
  do while source<>''
    amp=source~pos('&')
    if amp=0 then do
      entry=source; source=''
    end
    else do
      entry=source~left(amp-1); source=source~substr(amp+1)
    end
    eq=entry~pos('=')
    if eq=0 then return .nil
    name=self~decode(entry~left(eq-1))
    value=self~decode(entry~substr(eq+1))
    if name==.nil | value==.nil then return .nil
    if name='' | name~length>64 then return .nil
    if fields~hasIndex(name) then return .nil /* avoid HTTP parameter pollution */
    fields[name]=value
  end
  return fields

::method field class
  use strict arg record,name,default=''
  if record==.nil then return default
  if \record~hasIndex(name) then return default
  if record[name]==.nil then return default
  return record[name]~string

::method truncate class
  use strict arg text,maxLength
  if text==.nil then return ''
  s=text~string
  s=translate(s,'  ','0D0A'x)
  if s~length<=maxLength then return s
  return s~left(maxLength-1)||'…'
