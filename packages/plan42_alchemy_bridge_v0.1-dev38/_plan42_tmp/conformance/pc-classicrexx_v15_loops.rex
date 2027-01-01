/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v15_loops */
/* Plan42 1.5: UNTIL tests before its body (0 passes when the condition is true on entry); DO_WHILE tests after it, and CONTINUE goes to the test */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/81WTW/bMAz9K4JOGxAMTdZcsuNWYAWKdocVOwxFoESMo1SWPIlOVwT676Ncx/1y
   ZCddgJ7MiNSj+PgYacMl+LlTBSpr+IT/0MKcjtjw03jCri9/nl8wBI+ezWBhHTAVTSvv2YcTVgjv
   wbO7JRiGS2Bza6SKMEx5hq4ERiYYdPcfv7BvV9Nf388vzmo4sUBwhDZgwkj29YoyXV6fscwSINoK
   LgbyAc+tLDXQydbD8VRbW3haNJZOzSe/NzwepjKMyGPULXltQYaEuRYO6Oda6JJcm4d1rSiz0I/r
   JyEMnuBUQVSZygzFoHAZYI3bAGlYYPy+zLkWjofaFlLSslPZEnfnHoYQbgY8MtcXN0Poxo01PbhK
   g0rzWCH8LVwXuC2xKLEKr8PyI/GZJ/jMj8RnfjCfn7v5zPvxafbmc9iPUJMg1ByJ0FZcjd2w44ZP
   aad3S0UD3kKp6UepOlCi9Xa0WPmOoXKVaIp6U1NeJacWoTLkTvSrNSX86c44avqlFhX1O+rdcrmr
   5mdcJ+puPW/Yt7I+SjxNK5EK89U3kWuWLHALT9dnLuKBEPJCC4zRGxHYZhYS2l69TdsewBxJ2jX0
   rk4/zZxo9HbXDqGPGvbo5ndSrfvvbbb6ctYirdULaYWEqleJOlf/+6+1D34fYT+OLL2w2mh7N9Q3
   F3Gvd83e47pKjOsrlR4yrdTE7RtAqAbOkVuZOG6FcCKPr9WbGOoLmJObHtg8/AM8z9sffQsAAA==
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
    k = 0
    do while (\ (k >= 0))
        k = p42_add(k, 1)
    end
    say k
    m = 0
    do while (\ (m >= 3))
        m = p42_add(m, 1)
    end
    say m
    n = 10
    do until (\ (n < 5))
        n = p42_add(n, 1)
    end
    say n
    i = 0
    total = 0
    do until (\ (i < 4))
        i = p42_add(i, 1)
        if (i = 2) then do
            iterate
        end
        total = p42_add(total, i)
    end
    say (i) || " " || (total)
    j = 0
    seen = 0
    p42_first_1 = 1
    do forever
        if \p42_first_1 then do
            __p42_h1 = (j < 2)
            if p42_truthy(__p42_h1) then do
                __p42_h1 = (p42_floordiv(12, (2 - j)) > 0)
            end
            if \(p42_truthy(__p42_h1)) then leave
        end
        p42_first_1 = 0
        seen = p42_add(seen, p42_floordiv(12, (2 - j)))
        j = p42_add(j, 1)
    end
    say (j) || " " || (seen)
    return ''
