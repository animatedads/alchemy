/* bit-at-a-time CRC-16, independent of the server's table-driven reference */
::routine @NAME@ public
  use strict arg data
  poly = x2d('@POLY@')
  reg = x2d('@INIT@')
  xorout = x2d('@XOROUT@')
  refin = @REFIN@
  refout = @REFOUT@
  do i = 1 to length(data)
    b = c2d(substr(data, i, 1))
    if refin then b = crcReflect(b, 8)
    reg = c2d(bitxor(d2c(reg, 2), d2c(b * 256, 2)))
    do 8
      if reg >= 32768 then reg = c2d(bitxor(d2c((reg * 2) // 65536, 2), d2c(poly, 2)))
      else reg = (reg * 2) // 65536
    end
  end
  if refout then reg = crcReflect(reg, 16)
  reg = c2d(bitxor(d2c(reg, 2), d2c(xorout, 2)))
  return right(d2x(reg), 4, '0')

::routine crcReflect
  use strict arg v, w
  return x2d(b2x(reverse(right(x2b(d2x(v)), w, '0'))))
