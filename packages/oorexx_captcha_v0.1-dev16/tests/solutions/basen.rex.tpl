::routine @ENC@ public
  use strict arg data
  alphabet = '@ALPHABET@'
  numeric digits length(data) * 3 + 20
  base = length(alphabet)
  z = 0
  do while z < length(data)
    if substr(data, z + 1, 1) \== '00'x then leave
    z = z + 1
  end
  rest = substr(data, z + 1)
  out = ''
  if rest \== '' then do
    n = c2d(rest)
    do while n > 0
      out = substr(alphabet, n // base + 1, 1) || out
      n = n % base
    end
  end
  return copies(left(alphabet, 1), z) || out

::routine @DEC@ public
  use strict arg text
  alphabet = '@ALPHABET@'
  numeric digits length(text) * 2 + 20
  base = length(alphabet)
  z = 0
  do while z < length(text)
    if substr(text, z + 1, 1) \== left(alphabet, 1) then leave
    z = z + 1
  end
  n = 0
  do i = z + 1 to length(text)
    n = n * base + pos(substr(text, i, 1), alphabet) - 1
  end
  out = ''
  if n > 0 then out = d2c(n)
  return copies('00'x, z) || out
