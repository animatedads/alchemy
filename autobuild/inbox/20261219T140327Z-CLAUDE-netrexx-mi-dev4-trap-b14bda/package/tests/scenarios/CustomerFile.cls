/* CustomerFile.cls -- THE APP.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.
   Goes through a customer file (Name,"Address",Amount Spent), a block of rows a step, keeping the six sums a
   mean and a least-squares line of sales on name length need: n Sx Sy Sxy Sxx Syy (x = characters in the name,
   y = amount spent in pence).  Sums add, so steps add into parts and parts into files.  Its data is handed in
   (the contents of its Storage Fabric object).  It knows nothing of nodes, places, residency or failover. */
::class CustomerFile public
::method init
  expose lines rows
  use strict arg data, rows
  lines=.array~new
  do l over data~makeArray("0a"x); l=l~strip("T", "0d"x); if l\=="" then lines~append(l); end
::method steps
  expose lines rows
  return (lines~items+rows-1)%rows
::method zero
  return "0 0 0 0 0 0"
::method add
  use strict arg a, b
  numeric digits 40
  out=""; do i=1 to 6; out=out (word(a, i)+word(b, i)); end
  return out~strip
::method compute
  expose lines rows
  use strict arg k
  numeric digits 40
  n=0; sx=0; sy=0; sxy=0; sxx=0; syy=0
  do i=(k-1)*rows+1 to min(k*rows, lines~items)
    l=lines[i]; x=length(substr(l, 1, pos(',"', l)-1))
    amt=substr(l, lastpos(",", l)+1)~strip; y=trunc(substr(amt, verify(amt, "0123456789", "M"))*100)
    n+=1; sx+=x; sy+=y; sxy+=x*y; sxx+=x*x; syy+=y*y
  end
  return n sx sy sxy sxx syy
::method report
  use strict arg v
  numeric digits 40
  parse var v n sx sy sxy sxx syy
  mx=sx/n; my=sy/n/100; b=(n*sxy-sx*sy)/(n*sxx-sx*sx)/100; a=my-b*mx
  r=(n*sxy-sx*sy)/sqrt((n*sxx-sx*sx)*(n*syy-sy*sy))
  numeric digits 12
  return "customers="n "mean_sale="format(my,,2) "mean_name_len="format(mx,,2) "sale_per_name_char="format(b,,2) "r="format(r,,4)
::routine sqrt
  use arg v
  numeric digits 40
  g=v/2; do 300; n=(g+v/g)/2; if n=g then leave; g=n; end
  return g
