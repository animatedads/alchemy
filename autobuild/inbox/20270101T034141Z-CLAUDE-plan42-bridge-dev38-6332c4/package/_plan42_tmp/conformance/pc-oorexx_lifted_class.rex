/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: PyCounter */
/* Lifted-class conformance fixture (dev9, Claude (Opus 5.5)): attributes, constructor, defaults, dict assignment. */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/81Y23KjOBD9FZVeJqliPWAb37byNK9btfM+lSJCCJuNLLG6JHG5/O/bQmCwYxJf
   Zqb2DYS6+5zT3bRgi6kUL0zpQopEG2I0XmxxsS55knJJn+E2DLA2ylJjFeGJkBmDxWgaYCu0LUup
   DMsS9lYqpp0Xb9F95tyyNRPGP3olShRiCTc/HncBBndUFaUBU7zAfxU5mPxBOdEaAbRcqjURlKG8
   eAMADN1l7GUeoG+c2Azu/i6tRvEgvr9fIGKMKlJrmA6cqQctVYAylhPLDSxnBTUIXBdL4QANcIDX
   MrOcQejvm2/SCsMULNYsf2xx69ThDXBqdSGAaVJaVUrtDc1KCuQxP9VOnpAXFtggIxFB3zkR46Hf
   VcVlYJX5IKnMNtWFkxE8cpIy7mCQtQugGc8HzZosYcVTgLuyip1AqohXcAsJ5YnMc80MXswCzESW
   dJeGE7/GgYaQeDEO8P4S0mGIWrpt2yb4Pm76Tw1lD6KRBoPdC+G23b4L9lwg+8occaFOo1/AJW65
   xKe47OOex8VD332YdZ9G9JQkhShMkvTl3e9zic85WdbFVMNqbBswfq9ThCiyTprydUQ8JLioNvIC
   Ko247NSQw92utnIRGoZNCr3xY6O0c5MxKhWBLqkRKQZd5npYWM7BAjJDXN9BMICBGqR3znOAKscB
   qvw+hPdOu0+SOL4oiaOdK6Sj7thiznJzupQyp5oqliv3PN04QL+i7kZHkGct5NntdXcRwW6nvdvu
   s3lda8WHFOctxXm3RdqY5/VJatflNT3i7M7oD5Cktzmik80BFrd0hMNVd0O6eYiu7YF+tacf9cBh
   qRyMCJAYwrfV0qcKfnBF1GfTW1qUaHdtZPWeVK2PG2puPD9UIRq2MkTD9w3yf2J/XvXrlXy9pvqd
   3enqb0v5lip2/qsqvrJ+P8xcVIlTM2nPWF5IdxzyXOA81sDzdzX0flLPbPMqlTtDbXeOoi4yC0fU
   ulceP2cSXsZkeLoV4W3vj3E9JbYqgIqTwJN9p4Fgr51BRZtlYMtBB3zV+2R0xGLSycekM6KqcPu2
   +ilM2om0d/j+NV4Nwoqq6HKua7vpyMrNNfxd1g74Tzv8p6cg9nGOd78f/HHyOseLaPaxvs2L4jyI
   0prSmutAHvdJZ2RF8wOQp4Xd7tqaz35GzUfhIaJh2OncsFvzWbfme9F9TmHaYfDjy/OXx0uPlqdY
   jI9YRB0W0cHhEsw4o/WHs+ME78MPJt3zPu2FyNjbwYGzj19Xg9vD3Vxz0yNtuu/m4ScjOLeiAo+e
   1qQQfUNYATxwMGg/WN3u/XnaP+3O3oMBRfRGULzICdcsuHQGu0B358zf8DJlorhSRkurKPO+mj8+
   /vRS/9pBrysGP1hANV2knP2JPAzkfgYhoMRTQp/rTYr9awvFXBXkBWe1VPCTxOivuZIwE0T2tdwk
   1M+HQbmpPkPF0pKl2+ldj9oqgHGvNgk8VhleACSQT6/IMJ7A5jwi4ZRNGGXjeDTOw5CNaUrHk2hE
   o3lOCWERpTROJ1nKZnQ4Ymk6GWbTOE7JaEhmqZNUlwwSg6NBiHf/AVUMQEz0EgAA
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

/* Python function `main` converted to a Plan42 routine. */
c = .Counter~new("hits")
c~bump()
c~bump(5)
say p42_str(c~show())
d = p42_dict()
call p42_setindex d, "k", 7
say p42_str(p42_index(d, "k"))
exit 0

p42_syntax:
    p42_c = condition('O')
    if p42_c~at('ADDITIONAL') \== .nil then if p42_c~at('ADDITIONAL')~items = 2 then if p42_c~at('ADDITIONAL')[1] == 'P42EXIT' then exit p42_c~at('ADDITIONAL')[2]
    say 'Plan42 ooRexx runtime error:' rc 'at line' sigl
    say condition('O')~at('MESSAGE')
    exit rc

::routine p42_truthy
    use arg v
    if v == .nil then return 0
    if v~isA(.Collection) then return v~items > 0
    if \v~isA(.String) then return 1
    if v == '' then return 0
    if datatype(v, 'N') then return v \= 0
    if v == 'False' | v == 'None' then return 0
    return 1

::routine p42_add
    use arg a, b
    if datatype(a, 'N') & datatype(b, 'N') then return a + b
    return a || b

::routine p42_floordiv
    use arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'
    q = a % b
    if a // b \= 0 & ((a < 0) \= (b < 0)) then q = q - 1
    return q

::routine p42_mod
    use arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'
    r = a // b
    if r \= 0 & ((r < 0) \= (b < 0)) then r = r + b
    return r

::routine p42_char
    use arg s, i
    n = length(s)
    if i < 0 then i = n + i
    if i < 0 | i >= n then call p42_raise 'IndexError', 'string index out of range'
    return substr(s, i + 1, 1)

::routine p42_strslice
    use arg s, lo, hi
    n = length(s)
    if lo == '' then lo = 0
    if hi == '' then hi = n
    if lo < 0 then lo = max(n + lo, 0)
    if hi < 0 then hi = n + hi
    hi = min(hi, n)
    if hi <= lo then return ''
    return substr(s, lo + 1, hi - lo)

::routine p42_unresolved_impl
    use arg name
    say 'Plan42 unresolved ooRexx implementation:' name
    raise syntax 98.900 array('Plan42 unresolved ooRexx implementation:' name)

::routine p42_raise
    use arg typ, msg
    say 'Plan42 ooRexx raised:' typ msg
    raise syntax 98.900 array('Plan42 raised' typ':' msg)

::routine p42_index
    use arg obj, idx
    if obj = .nil then return .nil
    if obj~isA(.OrderedCollection) then do
        if idx < 0 then idx = obj~items + idx
        if idx < 0 | idx >= obj~items then call p42_raise 'IndexError', 'index out of range:' idx
        return obj[idx + 1]
    end
    if obj~isA(.MapCollection) then do
        if \obj~hasIndex(idx) then call p42_raise 'KeyError', idx
        return obj[idx]
    end
    if idx < 0 then idx = length(obj) + idx
    if idx < 0 | idx >= length(obj) then call p42_raise 'IndexError', 'string index out of range:' idx
    return substr(obj, idx + 1, 1)

::routine p42_setindex
    use arg obj, idx, val
    if obj~isA(.OrderedCollection) then do
        if idx < 0 then idx = obj~items + idx
        if idx < 0 | idx >= obj~items then call p42_raise 'IndexError', 'assignment index out of range:' idx
        obj[idx + 1] = val
        return
    end
    obj[idx] = val
    return

::routine p42_iter
    use arg obj
    if obj~isA(.MapCollection) then return obj~allIndexes
    if obj~isA(.Collection) then return obj~allItems
    a = .array~new
    do __i = 1 to length(obj)
        a~append(substr(obj, __i, 1))
    end
    return a

::routine p42_repr
    use arg x
    if x = .nil then return 'None'
    if x~isA(.String) then do
        if datatype(x, 'N') then return x
        if pos("'", x) > 0 & pos('"', x) = 0 then return '"' || x || '"'
        return "'" || x || "'"
    end
    return p42_str(x)

::routine p42_bool
    use arg b
    if b then return 'True'
    return 'False'

::routine p42_str
    use arg x
    if x = .nil then return 'None'
    if x~isA(.MapCollection) then do
        out = ''
        do k over x~allIndexes
            if out \== '' then out = out || ', '
            out = out || p42_repr(k) || ': ' || p42_repr(x[k])
        end
        return '{' || out || '}'
    end
    if x~isA(.Collection) then do
        out = ''
        do v over x~allItems
            if out \== '' then out = out || ', '
            out = out || p42_repr(v)
        end
        return '[' || out || ']'
    end
    return x

::routine p42_len
    use arg obj
    if obj~isA(.Collection) then return obj~items
    return length(obj)

::routine p42_number
    use arg x
    if \datatype(x, 'N') then call p42_raise 'ValueError', 'not a number:' x
    return x

::routine p42_cmp
    use arg a, op, b
    if \a~isA(.String) | \b~isA(.String) then select
        when op == 'eq' then return a = b
        when op == 'neq' then return a \= b
        when op == 'lt' then return a < b
        when op == 'lte' then return a <= b
        when op == 'gt' then return a > b
        otherwise return a >= b
    end
    if datatype(a, 'N') & datatype(b, 'N') then select
        when op == 'eq' then return a = b
        when op == 'neq' then return a \= b
        when op == 'lt' then return a < b
        when op == 'lte' then return a <= b
        when op == 'gt' then return a > b
        otherwise return a >= b
    end
    select
        when op == 'eq' then return a == b
        when op == 'neq' then return a \== b
        when op == 'lt' then return a << b
        when op == 'lte' then return a <<= b
        when op == 'gt' then return a >> b
        otherwise return a >>= b
    end

::routine p42_dict
    d = .directory~new
    do __i = 1 to arg() by 2
        d[arg(__i)] = arg(__i + 1)
    end
    return d

::routine p42_in
    use arg item, coll
    if coll = .nil then return 0
    if coll~isA(.MapCollection) then return coll~hasIndex(item)
    if coll~isA(.Collection) then return coll~hasItem(item)
    if pos(item, coll) > 0 then return 1
    return 0

::routine p42_slice
    use arg obj, first, last
    if obj = .nil then return .nil
    if obj~isA(.OrderedCollection) then size = obj~items
    else size = length(obj)
    if first = '' then first = 0
    if last = '' then last = size
    if first < 0 then first = max(size + first, 0)
    if last < 0 then last = size + last
    last = min(last, size)
    count = last - first
    if count <= 0 then do
        if obj~isA(.OrderedCollection) then return .array~new
        return ''
    end
    if obj~isA(.OrderedCollection) then return obj~section(first + 1, count)
    return substr(obj, first + 1, count)

::routine p42_ternary
    use arg cond, thenv, elsev
    if cond then return thenv
    return elsev

::routine p42_format
    use arg template, pairs
    out = template
    do __i = 1 to words(pairs)
        __pair = word(pairs, __i)
        parse var __pair __k '=' __v
        out = changestr('{' || __k || '}', out, __v)
    end
    return out

::class Counter
/* Python class `Counter` converted to a Plan42 class. */
::attribute count
::attribute label
::method init
    use arg label, start = 0
    /* Python method `__init__` converted to a Plan42 method. */
    self~label = label
    self~count = start
    return .nil
::method bump
    use arg by = 1
    /* Python method `bump` converted to a Plan42 method. */
    self~count = p42_add(self~count, by)
    return self~count
::method show
    /* Python method `show` converted to a Plan42 method. */
    return self~label || "=" || p42_str(self~count)

::options digits 30
