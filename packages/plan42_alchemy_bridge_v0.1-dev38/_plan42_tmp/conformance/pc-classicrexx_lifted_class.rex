/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: PyCounter */
/* Lifted-class conformance fixture (dev9, Claude (Opus 5.5)): attributes, constructor, defaults, dict assignment. */
signal on syntax name p42_syntax
numeric digits 30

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

call main
exit 0

p42_syntax:
    say 'Plan42 Regina runtime error:' rc 'at line' sigl
    exit rc

p42_truthy:
    procedure
    parse arg v
    if v == '' then return 0
    if datatype(v, 'N') then return v \= 0
    if v == 'False' | v == 'None' then return 0
    return 1

p42_add:
    procedure
    parse arg a, b
    if datatype(a, 'N') & datatype(b, 'N') then return a + b
    return a || b

p42_floordiv:
    procedure
    parse arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'
    q = a % b
    if a // b \= 0 & ((a < 0) \= (b < 0)) then q = q - 1
    return q

p42_mod:
    procedure
    parse arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'integer division or modulo by zero'
    r = a // b
    if r \= 0 & ((r < 0) \= (b < 0)) then r = r + b
    return r

p42_char:
    procedure
    parse arg s, i
    n = length(s)
    if i < 0 then i = n + i
    if i < 0 | i >= n then call p42_raise 'IndexError', 'string index out of range'
    return substr(s, i + 1, 1)

p42_strslice:
    procedure
    parse arg s, lo, hi
    n = length(s)
    if lo == '' then lo = 0
    if hi == '' then hi = n
    if lo < 0 then lo = max(n + lo, 0)
    if hi < 0 then hi = n + hi
    hi = min(hi, n)
    if hi <= lo then return ''
    return substr(s, lo + 1, hi - lo)

p42_unresolved_impl:
    procedure
    parse arg name
    say 'Plan42 unresolved Regina implementation:' name
    exit 99

p42_raise:
    procedure
    parse arg typ, msg
    say 'Plan42 Regina raised:' typ msg
    exit 98

p42_len:
    procedure
    parse arg obj
    return length(obj)

p42_number:
    procedure
    parse arg x
    if \datatype(x, 'N') then call p42_raise 'ValueError', 'not a number:' x
    return x

p42_cmp:
    procedure
    parse arg a, op, b
    if datatype(a, 'N') & datatype(b, 'N') then select
        when op = 'eq' then return a = b
        when op = 'neq' then return a \= b
        when op = 'lt' then return a < b
        when op = 'lte' then return a <= b
        when op = 'gt' then return a > b
        otherwise return a >= b
    end
    select
        when op = 'eq' then return a == b
        when op = 'neq' then return a \== b
        when op = 'lt' then return a << b
        when op = 'lte' then return a <<= b
        when op = 'gt' then return a >> b
        otherwise return a >>= b
    end

p42_index:
    procedure
    parse arg obj, idx
    if datatype(idx, 'W') then return word(obj, idx + 1)
    do __i = 1 to words(obj)
        __pair = word(obj, __i)
        parse var __pair __k '=' __v
        if __k = idx then return __v
    end
    return ''

p42_in:
    procedure
    parse arg item, coll
    if wordpos(item, coll) > 0 then return 1
    do __i = 1 to words(coll)
        __pair = word(coll, __i)
        parse var __pair __k '=' __v
        if __k = item then return 1
    end
    return 0

p42_slice:
    procedure
    parse arg obj, first, last
    first = first + 1
    if last = '' then last = words(obj)
    count = last - first + 1
    if count < 0 then count = 0
    return subword(obj, first, count)

p42_ternary:
    procedure
    parse arg cond, thenv, elsev
    if cond then return thenv
    return elsev

p42_format:
    procedure
    parse arg template, pairs
    out = template
    do __i = 1 to words(pairs)
        __pair = word(pairs, __i)
        parse var __pair __k '=' __v
        out = changestr('{' || __k || '}', out, __v)
    end
    return out

p42_method:
    procedure
    parse arg obj, method, a1, a2
    select
        when method = 'get' then return p42_index(obj, a1)
        when method = 'strip' then return strip(obj)
        when method = 'upper' then return translate(obj)
        when method = 'lower' then return translate(obj, 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')
        when method = 'words' then return words(obj)
        when method = 'word' then return word(obj, a1)
        otherwise do
            say 'Plan42 unresolved Regina method:' method
            exit 97
        end
    end

main:
    procedure
    /* Python function `main` converted to a Plan42 routine. */
    c = p42_unresolved_impl("expr:new")
    __p42_discard = p42_method(c, "bump", '', '')
    __p42_discard = p42_method(c, "bump", 5, '')
    say p42_method(c, "show", '', '')
    d = ""
    call p42_unresolved_impl 'assignment to index'
    say p42_index(d, "k")
    return ''
