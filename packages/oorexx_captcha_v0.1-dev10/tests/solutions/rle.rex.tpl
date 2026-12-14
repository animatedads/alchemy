::routine @ENC@ public
  use strict arg data
  e = x2c('@ESCAPE@')
  minRun = @MINRUN@
  out = ''
  i = 1
  do while i <= length(data)
    b = substr(data, i, 1)
    j = i
    do while j < length(data)
      if substr(data, j + 1, 1) \== b then leave
      j = j + 1
    end
    n = j - i + 1
    if b == e | n >= minRun then do
      do while n > 0
        k = min(n, 255)
        out = out || e || b || d2c(k, 1)
        n = n - k
      end
    end
    else out = out || copies(b, n)
    i = j + 1
  end
  return out

::routine @DEC@ public
  use strict arg data
  e = x2c('@ESCAPE@')
  out = ''
  i = 1
  do while i <= length(data)
    b = substr(data, i, 1)
    if b == e then do
      out = out || copies(substr(data, i + 1, 1), c2d(substr(data, i + 2, 1)))
      i = i + 3
    end
    else do
      out = out || b
      i = i + 1
    end
  end
  return out
