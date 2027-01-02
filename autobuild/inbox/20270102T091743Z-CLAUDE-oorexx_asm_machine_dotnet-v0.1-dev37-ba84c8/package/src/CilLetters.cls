/* CilLetters.cls - oorexx_asm_machine_dotnet v0.1-dev36
 *
 * Texts as UTF-16 code units, two bytes each, and their small and capital letters with the table of CilUnicode.cls.
 * Measured: tests/assemblies/csharp137.cs.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2, Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilUnicode.cls"
::options digits 20

::class CilLetters public
::constant module_version "0.1-dev36"
::constant module_lastChanged "2027-01-02"
/* Small or capital letters (dev36), of two bytes for every code unit.  english: the culture is en-GB, which has the small i for
   U+0130 and the capital I for U+0131; the culture without a country has not (all 65536 were compared). */
::method cased class
  use arg w,up,english=.false,whole=.true
  if self~narrowOnly(w) then if up then return w~upper; else return w~lower
  out=.mutableBuffer~new("",w~length); n=w~length
  do i=1 to n by 2
    u=c2d(w~substr(i,2))
    if u>=55296 & u<=57343 then do
      if whole then self~pairs(w,i,u)
      out~append(d2c(u,2)); iterate
    end
    if up then do; v=.CilUnicode~upper(u); if english & u=305 then v=73; end
    else do; v=.CilUnicode~lower(u); if english & u=304 then v=105; end
    out~append(d2c(v,2))
  end
  return out~string
::method folded class                        /* for the comparison by code units without regard to case: capital letters, but the long s stays itself */
  use arg w
  if self~narrowOnly(w) then return w~upper
  out=.mutableBuffer~new("",w~length)
  do i=1 to w~length by 2
    u=c2d(w~substr(i,2))
    if u>=55296 & u<=57343 then self~pairs(w,i,u); else if u\=383 then u=.CilUnicode~upper(u)
    out~append(d2c(u,2))
  end
  return out~string
::method narrowOnly class                    /* only ASCII?  The first byte of every two is 0, the second below 128 */
  use arg w
  return verify(w~bitAnd(copies("FF80"x,w~length%2)),"00"x)=0
::method pairs class private                 /* the letters above U+FFFF that have two cases are not in the table */
  use arg w,i,u
  if u>=56320 then return
  p=(u-55296)*1024+c2d((w||"0000"x)~substr(i+2,2))-56320+65536
  do r over .array~of("10400 1044F","104B0 104FB","10570 105BC","10C80 10CF2","118A0 118DF","16E40 16E7F","1E900 1E943")
    parse var r a b; if p>=a~x2d & p<=b~x2d then call fault "NOT_MODELLED","small and capital letters of the character U+"p~d2x,"Those up to U+FFFF are known."
  end
::method wide class                        /* UTF-8 -> two bytes for every UTF-16 code unit */
  use arg text
  if verify(text,xrange("00"x,"7F"x))=0 then do
    out=.mutableBuffer~new
    do i=1 to text~length; out~append("00"x,text~subchar(i)); end
    return out~string
  end
  out=.mutableBuffer~new; i=1; n=text~length
  do while i<=n
    c=c2d(text~subchar(i))
    select
      when c<128 then do; u=c; k=1; end
      when c<224 then do; u=(c-192)*64+c2d(text~subchar(i+1))-128; k=2; end
      when c<240 then do; u=((c-224)*64+c2d(text~subchar(i+1))-128)*64+c2d(text~subchar(i+2))-128; k=3; end
      otherwise u=(((c-240)*64+c2d(text~subchar(i+1))-128)*64+c2d(text~subchar(i+2))-128)*64+c2d(text~subchar(i+3))-128; k=4
    end
    if u>65535 then do
      u=u-65536
      out~append(d2c(55296+u%1024,2),d2c(56320+u//1024,2))
    end
    else out~append(d2c(u,2))
    i=i+k
  end
  return out~string
::method narrow class                      /* code units -> UTF-8; a half of a pair that stands alone is written as it is */
  use arg w
  out=.mutableBuffer~new; i=1; n=w~length
  do while i<n
    u=c2d(w~substr(i,2)); i=i+2
    if u>=55296 & u<56320 & i<n then do
      v=c2d(w~substr(i,2))
      if v>=56320 & v<57344 then do; u=65536+(u-55296)*1024+v-56320; i=i+2; end
    end
    select
      when u<128 then out~append(d2c(u))
      when u<2048 then out~append(d2c(192+u%64),d2c(128+u//64))
      when u<65536 then out~append(d2c(224+u%4096),d2c(128+(u%64)//64),d2c(128+u//64))
      otherwise out~append(d2c(240+u%262144),d2c(128+(u%4096)//64),d2c(128+(u%64)//64),d2c(128+u//64))
    end
  end
  return out~string
