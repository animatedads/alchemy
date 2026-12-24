/* GtPatterns.cls - C++ programs made from the patterns in features.txt, the same for the same seed everywhere.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 24 December 2026.                                     */
::options digits 20
::class GtRandom public                    /* Lehmer, as in oorexx_rexxmas_witness */
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method init
  expose state
  use strict arg seed
  state=(seed*7919+104729)//2147483647
  if state=0 then state=1
  do 5; self~below(2); end
::method below                             /* 0 .. n-1 */
  expose state
  use strict arg n
  state=state*48271//2147483647
  return state*n%2147483647

::class GtProgram public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::attribute name                           /* pattern and seed */
::attribute pattern
::attribute heads                          /* definitions */
::attribute lines                          /* the body: arrays of text, may be left out, line in features.txt */
::attribute whole                          /* the text of a program that is not from a pattern, else "" */
::method init
  use strict arg name,pattern
  self~name=name; self~pattern=pattern; self~heads=.array~new; self~lines=.array~new; self~whole=""
::constant HEADERS "algorithm array cmath deque functional iomanip iostream map memory numeric optional queue set sstream stack stdexcept string tuple unordered_map utility vector"
::method includes class
  t=""
  do w over self~HEADERS~makearray(" "); t=t"#include <"w">"||"0a"x; end
  return t
::method text                              /* function name -> definitions and that function */
  use strict arg function
  if self~whole\=="" then return self~whole~changestr("int main() {","int" function||"() {")
  t=""
  do l over self~heads; t=t||l||"0a"x; end
  t=t"int" function"(){"||"0a"x
  do l over self~lines; t=t||" "l[1]||"0a"x; end
  return t" return 0;"||"0a"x"}"||"0a"x
::method alone                             /* only one of the lines that may be left out */
  use strict arg keep
  p=self~class~new(self~name,self~pattern); p~heads=self~heads
  do i=1 to self~lines~items
    if i=keep | \self~lines[i][2] then p~lines~append(self~lines[i])
  end
  return p

::class GtPatterns public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-24"
::method init
  expose names heads bodies
  use strict arg file
  names=.array~new; heads=.directory~new; bodies=.directory~new; now=""; number=0; inBody=.false
  s=.stream~new(file)
  if s~open("read")\=="READY:" then raise syntax 98.900 array("cannot read" file)
  do l over s~arrayIn
    number=number+1
    if l~left(3)=="== " then do
      now=l~substr(4)~strip; names~append(now); heads[now]=.array~new; bodies[now]=.array~new; inBody=.false
      iterate
    end
    if now=="" | l~strip=="" then iterate
    if l=="--" then do; inBody=.true; iterate; end
    if inBody then bodies[now]~append(.array~of(l,number))
    else heads[now]~append(l)
  end
  s~close
::method names
  expose names
  return names
::method make                              /* seed -> a program */
  expose names heads bodies random fixed
  use strict arg seed
  random=.GtRandom~new(seed); fixed=.directory~new
  name=names[random~below(names~items)+1]
  do c over "ABCDEF"~makearray(""); fixed[c]=random~below(9)+1; end
  p=.GtProgram~new(name"."seed,name)
  do l over heads[name]; p~heads~append(self~fill(l)); end
  shuffle=.array~new
  do b over bodies[name]
    l=b[1]; mark=l~left(2)
    if mark\=="$~" then self~drain(p,shuffle)
    select case mark
      when "$~" then if random~below(100)<65 then shuffle~append(.array~of(self~fill(l~substr(3)),.true,b[2]))
      when "$?" then if random~below(2)=1 then p~lines~append(.array~of(self~fill(l~substr(3)),.true,b[2]))
      when "$*" then do random~below(3)+1; p~lines~append(.array~of(self~fill(l~substr(3)),.true,b[2])); end
      otherwise p~lines~append(.array~of(self~fill(l),.false,b[2]))
    end
  end
  self~drain(p,shuffle)
  return p
::method drain private
  expose random
  use strict arg p,shuffle
  do while shuffle~items>0
    i=random~below(shuffle~items)+1
    p~lines~append(shuffle[i]); shuffle~delete(i)
  end
::method fill private
  expose random fixed
  use strict arg t
  out=""
  do forever
    k=t~pos("$")
    if k=0 then return out||t
    out=out||t~left(k-1); c=t~substr(k+1,1); t=t~substr(k+2)
    select
      when c=="0" then out=out||random~below(90)+10
      when c~datatype("W") then out=out||random~below(9)+1
      when fixed[c]\==.nil then out=out||fixed[c]
      when c=="[" then do                      /* to its own $], parted at its own $| */
        depth=0; part=.array~of(""); 
        do forever
          j=t~pos("$")
          if j=0 then raise syntax 98.900 array("a $[ without its $]")
          d=t~substr(j+1,1); piece=t~left(j-1); t=t~substr(j+2)
          part[part~items]=part[part~items]||piece
          if depth=0 & d=="]" then leave
          if depth=0 & d=="|" then do; part~append(""); iterate; end
          if d=="[" then depth=depth+1
          if d=="]" then depth=depth-1
          part[part~items]=part[part~items]"$"d
        end
        out=out||self~fill(part[random~below(part~items)+1])
      end
      otherwise raise syntax 98.900 array("nothing is known for $"c)
    end
  end
