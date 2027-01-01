/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v15_loops */
/* Plan42 1.5: UNTIL tests before its body (0 passes when the condition is true on entry); DO_WHILE tests after it, and CONTINUE goes to the test */
signal on syntax name p42_syntax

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

k = 0
do while (\ (k >= 0))
    k = p42_add(k, 1)
end
say p42_str(k)
m = 0
do while (\ (m >= 3))
    m = p42_add(m, 1)
end
say p42_str(m)
n = 10
do until (\ (n < 5))
    n = p42_add(n, 1)
end
say p42_str(n)
i = 0
total = 0
do until (\ (i < 4))
    i = p42_add(i, 1)
    if (i = 2) then do
        iterate
    end
    total = p42_add(total, i)
end
say p42_str(p42_str(i) || " " || p42_str(total))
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
say p42_str(p42_str(j) || " " || p42_str(seen))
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

::options digits 30
