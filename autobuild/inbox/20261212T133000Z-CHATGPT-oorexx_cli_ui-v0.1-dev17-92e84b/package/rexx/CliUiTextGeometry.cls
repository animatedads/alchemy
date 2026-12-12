/* Renderer-only UTF-8 scalar geometry. Byte offsets remain application truth. */
::class CliUiTextGeometry public
::method decode class
  use strict arg text,position
  first=c2d(text~substr(position,1))
  if first<128 then return .array~of(first,1)
  select
    when first<194 then return .array~of(63,1)
    when first<=223 then do; needed=2; scalar=first-192; end
    when first<=239 then do; needed=3; scalar=first-224; end
    when first<=244 then do; needed=4; scalar=first-240; end
    otherwise return .array~of(63,1)
  end
  if position+needed-1>text~length then return .array~of(63,1)
  scalar=self~continuation(text,position+1,needed-1,scalar)
  if scalar<0 then return .array~of(63,1)
  if needed=3 then do
    if scalar<2048 then return .array~of(63,1)
  end
  if needed=4 then do
    if scalar<65536 then return .array~of(63,1)
  end
  if scalar>=55296 then do
    if scalar<=57343 then return .array~of(63,1)
  end
  if scalar>1114111 then return .array~of(63,1)
  return .array~of(scalar,needed)
::method continuation class
  use strict arg text,position,remaining,scalar
  if remaining=0 then return scalar
  nextByte=c2d(text~substr(position,1))
  if nextByte<128 | nextByte>191 then return -1
  return self~continuation(text,position+1,remaining-1,scalar*64+nextByte-128)
::method contains class
  use strict arg ranges,scalar
  low=1; high=ranges~words
  do while low<=high
    middle=(low+high)%2
    parse value ranges~word(middle) with lower ':' upper
    select
      when scalar<lower then high=middle-1
      when scalar>upper then low=middle+1
      otherwise return .true
    end
  end
  return .false
::method geometry class
  use strict arg text,position
  decoded=self~decode(text,position)
  scalar=decoded[1]; bytes=decoded[2]
  if scalar<32 | scalar=127 then return .array~of(' ',1,bytes)
  if scalar<128 then return .array~of(d2c(scalar),1,bytes)
  if scalar<=159 then return .array~of(' ',1,bytes)
  if self~contains(.CliUiUnicodeRanges~format,scalar) then return .array~of(' ',1,bytes)
  glyph=text~substr(position,bytes)
  if self~contains(.CliUiUnicodeRanges~zero,scalar) then return .array~of(glyph,0,bytes)
  if self~contains(.CliUiUnicodeRanges~wide,scalar) then return .array~of(glyph,2,bytes)
  return .array~of(glyph,1,bytes)
::method width class
  use strict arg text
  if verify(text,xrange("20"x,"7e"x))=0 then return text~length
  position=1; cells=0
  do while position<=text~length
    unit=self~geometry(text,position)
    cells=cells+unit[2]
    position=position+unit[3]
  end
  return cells
::method slice class
  use strict arg text,first,width
  if width<=0 then return ''
  if verify(text,xrange('20'x,'7e'x))=0 then do
    if first>text~length then return ''
    return text~substr(first,min(width,text~length-first+1))
  end
  position=1; column=1; output=''; baseVisible=.false
  limit=first+width
  do while position<=text~length
    unit=self~geometry(text,position)
    cells=unit[2]
    if cells=0 then do
      if baseVisible then output=output||unit[1]
    end
    else do
      baseVisible=.false
      if column>=limit then leave
      if column>=first then do
        if column+cells>limit then leave
        output=output||unit[1]
        baseVisible=.true
      end
      else do
        if column+cells>first then output=output||' '
      end
      column=column+cells
    end
    position=position+unit[3]
  end
  return output
::method clip class
  use strict arg text,width
  return self~slice(text,1,width)
::method markedClip class
  use strict arg text,width
  if width<=0 then return ''
  if self~width(text)<=width then return self~clip(text,width)
  if width=1 then return self~clip(text,width)
  return self~clip(text,width-1)||'>'
::method previousByte class
  use strict arg text,caret
  if caret<=1 then return 1
  caret=min(caret,text~length+1)
  do position=max(1,caret-4) to caret-1
    decoded=self~decode(text,position)
    if position+decoded[2]>=caret then return position
  end
  return caret-1
::method boundary class
  use strict arg text,position
  position=max(1,min(position,text~length+1))
  do candidate=max(1,position-3) to position-1
    decoded=self~decode(text,candidate)
    if candidate+decoded[2]>position then return candidate
  end
  return position
::method byteAtCell class
  use strict arg text,wanted
  position=1; column=1
  do while position<=text~length
    unit=self~geometry(text,position)
    if unit[2]>0 then do
      if column+unit[2]>wanted then return position
    end
    column+=unit[2]
    position+=unit[3]
  end
  return position
::method encode class
  use strict arg scalar
  if scalar<0 | scalar>1114111 then return '?'
  if scalar>=55296 then do
    if scalar<=57343 then return '?'
  end
  if scalar<128 then return d2c(scalar)
  if scalar<2048 then return d2c(192+scalar%64)||d2c(128+scalar//64)
  if scalar<65536 then return d2c(224+scalar%4096)||d2c(128+(scalar%64)//64)||d2c(128+scalar//64)
  return d2c(240+scalar%262144)||d2c(128+(scalar%4096)//64)||d2c(128+(scalar%64)//64)||d2c(128+scalar//64)
::requires 'CliUiUnicodeRanges.cls'
