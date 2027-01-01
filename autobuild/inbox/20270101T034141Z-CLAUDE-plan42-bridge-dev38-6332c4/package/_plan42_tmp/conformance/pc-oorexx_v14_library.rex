/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v14_library */
/* Plan42 1.4: the library table (text, list, dictionary, number) through impl_use, and the same functions reached by METHOD nodes */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/81abW/iOBD+K1Y+3UksKrTbXvut0q20H3Zv78NJd1JbVU48EHeNHdkOpUX893MC
   FKjiiQmGrSoV8Ns8M+OXecaeJwxMpnlhuZLJTfK3oPJiSAb9ixticyCCp5rqF2JpKoD8ZmFme67Q
   uP+MZ1UnV9sjspykoH93XbQqxznhk0I8lgZ6hEpWD2ToBMiolHUfQzTQLAdG0hfy/cs/X3/8SaRy
   SJJeMlGsFOCgTAcXjyvxrnhZfXM3T1LFXuov0g3p2lWdVOG+MMgE1eB+TqkoXdV8WS64BU3Fpjwh
   5CsIoXrkX6UFIyRZLHrzBGaFrjpRPTb15+ZHg7Qp1cniobcuLzSMQGtgfWM1l+P6o1g3XtujErQs
   GSk9odbVW3B11FZj3M3p4iFZt1ClLUqbxEcmPi40fTxod97ZMJvlfDaru/hadPF0d0Df+X/AcBeq
   Z9CnFVkWRVyR+Zdv336gIjNacEsFf4WYcmkv7fUyzN093N2F6xETECH2WRFCnpVmhtxbkoMGcloM
   SsK9dDDutfvINbhf7QAEl2BiovhUt3bFE9yDmPNSrDKrlVpVGouq+KS4jKlcSqX7w9BRidXe/oVv
   neA2xAxOi1hSfJqMuGSnRTT7YHhaDJSpUgYt5LeoZw3NI89Yqq0hz9zmJK0n1O5QDkumnBGiKJe2
   aLcEU2HxqshHe6kHkq2Uk8dWrm1uV1B8qoEw8BiqE1NgXPhriRsR1a2LwRgfc2sOsdTwbHiJGoKb
   WkgsFwuwruggyDTNBi2QqShyerDrKq8pKV4IAnrbBsEH4cUQmZqXmGqvIy7E/nvc+8jda1kE1wUa
   sj6VpnGOpBHk+ldxHz80m0G10o27eXoY57hFYblAMOIpdX2FnkB5UFS/6u6IPsa320K3z35Pnfur
   BmfvorZG5RsQ1nTTP2yjWSoJferIDhIp1LJjgfBWXfnxcWlA23B8Xljtc8rX1YvNKG2h2/ztJOtj
   WkHD1J0H8DHBFaqI6h/vFD6LhuEI5gmgmufYftXOJGtFXcr0RHvJFTYdJ2r6a2cjbknfPsdgdpqp
   iqAIJmlBydA9drdy0h4w7T3qpDmtkR04Kp3tF0e5MIq4KIrMs0WQQ1uzQgWg/k1ui0IA1mDEx0no
   oj7gkGtTBIkIhhG2o9XBxGImHah0N0S6hCDO1qb/GeKiNvIRYgAHNhZVpULE03twbL2baeHefBdT
   etuIKxQMoQsgHQdZXev9hBfM0pW0lmu9Qc0L8HHSgHGGizdVqjtOnG6wsNOlUqDJM5WA/hjsIWdc
   KITXVzTd5a4A4mGMgbUTlozWhN6qOheqj2HHbO8ookZtwDIY0VKcxNkYyOvro6HE4XqlukXbcJF0
   jNO3I8DacieCGHFnOZDo7QHBXznGN5bYEMPPlNeQs+Dy/WHgVaQsWBXZtlKsVW+rLBV7P105W+zE
   J3UjagwfVzG9u22ptsbN2G+DCRjZLVq3I3ub11FW2VPzcb7dfLrTtDaI4xA3nRfTMhLyGcqRhcfq
   dVCNX1fjJz+r78lDA0H1anJgovvT50b4jsXkfZqarnns806JwKEfSxCZ2x/LAJF4VKIX6J1hH/HP
   SCilu3po2Ed0z4CLruYeIORt8Idf5jhjUe29krKzBpFMfkDiPeQmfpNQT5+2lu8Oiu3lOwGbKxaQ
   JPMIf/mFwjEC+7yNa5PFj4zLO9BG9vp1y1Ky/yFUs2j/wbyR8PZGCRVBSUpItr8cjOFtMKyYwo55
   WYBpO8iVqoDATHhEVF7rv/l+bykC5EGvKbftv0k7x5nhbf23UhGrphO6OSHd22Trnqy5nwXVdLm9
   VU1NAW4HT9yj52TxPy70PH4RLQAA
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

s = "  Hello, World  "
say p42_str("[" || p42_str(p42_s_strip(s)) || "]")
say p42_str("[" || p42_str(p42_s_lstrip(s)) || "]")
say p42_str("[" || p42_str(p42_s_rstrip(s)) || "]")
say p42_str(p42_s_strip("xxhixx", "x"))
say p42_str(p42_s_lower("MiXed"))
say p42_str(p42_s_upper("MiXed"))
say p42_str(p42_s_capitalize("hELLO"))
say p42_str(p42_s_split("a,b,,c", ","))
say p42_str(p42_s_split("  two   words 	 here "))
say p42_str(p42_s_splitlines(("one" || '0a'x || "two" || '0d'x || '0a'x || "three" || '0a'x)))
say p42_str(p42_s_join("-", .array~of("a", "b", "c")))
say p42_str(p42_s_replace("banana", "an", "AN"))
say p42_str(p42_s_find("banana", "nan"))
say p42_str(p42_s_find("banana", "x"))
say p42_str(p42_s_count("banana", "an"))
if p42_truthy(p42_s_startswith("banana", "ban")) then do
    say p42_str("starts with ban")
end
if p42_truthy(p42_s_endswith("banana", "nan")) then do
    say p42_str("ends with nan")
end
else do
    say p42_str("does not end with nan")
end
if p42_truthy(p42_s_isdigit("2026")) then do
    say p42_str("digits")
end
if p42_truthy(p42_s_isalpha("abc1")) then do
    say p42_str("letters")
end
else do
    say p42_str("not only letters")
end
say p42_str(p42_s_zfill("-42", 6))
say p42_str("[" || p42_str(p42_s_ljust("ab", 4)) || "][" || p42_str(p42_s_rjust("ab", 4, ".")) || "]")
say p42_str(p42_s_ord("A"))
say p42_str(p42_s_chr(97))
nums = .array~of(5, 3, 10)
__p42_discard = p42_l_append(nums, 1)
__p42_discard = p42_l_insert(nums, 1, 7)
say p42_str(nums)
say p42_str(p42_l_sorted(nums))
__p42_discard = p42_l_sort(nums)
say p42_str(nums)
__p42_discard = p42_l_reverse(nums)
say p42_str(nums)
say p42_str(p42_l_pop(nums))
say p42_str(p42_l_pop(nums, 0))
say p42_str(nums)
__p42_discard = p42_l_extend(nums, .array~of(3, 3))
__p42_discard = p42_l_remove(nums, 7)
say p42_str(nums)
say p42_str(p42_l_index(nums, 3))
say p42_str(p42_l_count(nums, 3))
say p42_str(p42_str(p42_l_sum(nums)) || " " || p42_str(p42_l_min(nums)) || " " || p42_str(p42_l_max(nums)))
say p42_str(p42_l_sorted(.array~of("pear", "Apple", "fig")))
say p42_str(p42_l_reversed(.array~of(1, 2, 3)))
if p42_truthy(p42_l_any(.array~of(0, "", 4))) then do
    say p42_str("any true")
end
if p42_truthy(p42_l_all(.array~of(1, "", 4))) then do
    say p42_str("all true")
end
else do
    say p42_str("not all true")
end
d = p42_dict("a", 1, "b", 2)
say p42_str(p42_d_get(d, "a"))
say p42_str(p42_d_get(d, "zz", "none"))
say p42_str(p42_str(p42_d_get(d, "zz")))
say p42_str(p42_d_setdefault(d, "c", 3))
say p42_str(p42_d_setdefault(d, "c", 99))
say p42_str(p42_l_sorted(p42_d_keys(d)))
say p42_str(p42_l_sorted(p42_d_values(d)))
say p42_str(p42_d_pop(d, "a"))
say p42_str(p42_d_pop(d, "a", "gone"))
__p42_discard = p42_d_update(d, p42_dict("z", 26))
total = 0
do __p42_e1 over p42_iter(p42_d_items(d))
    __p42_u1 = p42_unpack(__p42_e1, 2)
    k = __p42_u1[1]
    v = __p42_u1[2]
    total = p42_add(total, v)
end
say p42_str(total)
say p42_str(p42_str(p42_m_abs(-5)) || " " || p42_str(p42_m_min(3, 1, 2)) || " " || p42_str(p42_m_max(3, 11)))
say p42_str(p42_str(p42_m_floor(-2.5)) || " " || p42_str(p42_m_ceil(2.1)) || " " || p42_str(p42_m_gcd(12, 18)))
items = .array~new
__p42_discard = p42_send(items, "append", .array~of("x"))
__p42_discard = p42_send(items, "append", .array~of("y"))
__p42_discard = p42_send(items, "insert", .array~of(0, "w"))
say p42_str(p42_send(",", "join", .array~of(items)))
say p42_str(p42_send("a b  c", "split", .array~new))
say p42_str(p42_send(d, "get", .array~of("b")))
say p42_str(p42_send(d, "get", .array~of("nope", 0)))
say p42_str(p42_len(p42_send(d, "items", .array~new)))
__p42_discard = p42_send(items, "remove", .array~of("x"))
say p42_str(items)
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

::routine p42_unpack
    use arg value, count
    items = p42_iter(value)
    if items~items \= count then call p42_raise 'ValueError', 'unpack needs' count 'values, got' items~items
    return items

::routine p42_map
    use arg d, what
    if d == .nil then call p42_raise 'TypeError', what 'needs a dictionary, got nil'
    if \d~isA(.Directory) then call p42_raise 'TypeError', what 'needs a dictionary'
    return d

::routine p42_d_get
    use arg d, k, default = .nil
    call p42_map d, 'get'
    if d~hasIndex(k) then return d[k]
    return default

::routine p42_d_items
    use arg d
    call p42_map d, 'items'
    r = .array~new
    do k over d~allIndexes
        r~append(.array~of(k, d[k]))
    end
    return r

::routine p42_d_keys
    use arg d
    call p42_map d, 'keys'
    return d~allIndexes

::routine p42_d_pop
    use arg d, k, default
    call p42_map d, 'pop'
    if d~hasIndex(k) then do
        v = d[k]
        d~remove(k)
        return v
    end
    if arg(3, 'E') then return default
    call p42_raise 'KeyError', k

::routine p42_d_setdefault
    use arg d, k, default
    call p42_map d, 'setdefault'
    if \d~hasIndex(k) then d[k] = default
    return d[k]

::routine p42_d_update
    use arg d, other
    call p42_map d, 'update'
    call p42_map other, 'update'
    do k over other~allIndexes
        d[k] = other[k]
    end
    return .nil

::routine p42_d_values
    use arg d
    call p42_map d, 'values'
    r = .array~new
    do k over d~allIndexes
        r~append(d[k])
    end
    return r

::routine p42_l_all
    use arg x
    a = p42_iter(x)
    do i = 1 to a~items
        if \p42_truthy(a[i]) then return 0
    end
    return 1

::routine p42_l_any
    use arg x
    a = p42_iter(x)
    do i = 1 to a~items
        if p42_truthy(a[i]) then return 1
    end
    return 0

::routine p42_list
    use arg l, what
    if l == .nil then call p42_raise 'TypeError', what 'needs a list, got nil'
    if \l~isA(.Array) then call p42_raise 'TypeError', what 'needs a list'
    return l

::routine p42_l_append
    use arg l, x
    call p42_list l, 'append'
    l~append(x)
    return .nil

::routine p42_same
    use arg a, b
    if a == .nil | b == .nil then return a == b
    if a~isA(.String) & b~isA(.String) then do
        if datatype(a, 'N') & datatype(b, 'N') then return a = b
        return a == b
    end
    return a = b

::routine p42_l_count
    use arg l, x
    call p42_list l, 'count'
    n = 0
    do i = 1 to l~items
        if p42_same(l[i], x) then n = n + 1
    end
    return n

::routine p42_l_extend
    use arg l, other
    call p42_list l, 'extend'
    more = p42_iter(other)
    do i = 1 to more~items
        l~append(more[i])
    end
    return .nil

::routine p42_l_where
    use arg l, x
    do i = 1 to l~items
        if p42_same(l[i], x) then return i
    end
    return 0

::routine p42_l_index
    use arg l, x
    call p42_list l, 'index'
    i = p42_l_where(l, x)
    if i = 0 then call p42_raise 'ValueError', 'index: value is not in the list'
    return i - 1

::routine p42_l_insert
    use arg l, pos, x
    call p42_list l, 'insert'
    n = l~items
    if pos < 0 then pos = n + pos
    if pos < 0 then pos = 0
    if pos > n then pos = n
    if pos = 0 then l~insert(x, .nil)
    else l~insert(x, pos)
    return .nil

::routine p42_l_kind
    use arg a, what
    nums = 1
    do i = 1 to a~items
        x = a[i]
        if x == .nil then call p42_raise 'TypeError', what 'of nil'
        if \x~isA(.String) then call p42_raise 'TypeError', what 'needs numbers or text'
        if \datatype(x, 'N') then nums = 0
    end
    return nums

::routine p42_l_max
    use arg x
    a = p42_iter(x)
    if a~items = 0 then call p42_raise 'ValueError', 'max of an empty collection'
    nums = p42_l_kind(a, 'max')
    r = a[1]
    do i = 2 to a~items
        if nums then do
            if a[i] > r then r = a[i]
        end
        else if a[i] >> r then r = a[i]
    end
    return r

::routine p42_l_min
    use arg x
    a = p42_iter(x)
    if a~items = 0 then call p42_raise 'ValueError', 'min of an empty collection'
    nums = p42_l_kind(a, 'min')
    r = a[1]
    do i = 2 to a~items
        if nums then do
            if a[i] < r then r = a[i]
        end
        else if a[i] << r then r = a[i]
    end
    return r

::routine p42_l_pop
    use arg l, pos = (-1)
    call p42_list l, 'pop'
    n = l~items
    if n = 0 then call p42_raise 'IndexError', 'pop from an empty list'
    if pos < 0 then pos = n + pos
    if pos < 0 | pos >= n then call p42_raise 'IndexError', 'pop index out of range'
    v = l[pos + 1]
    l~delete(pos + 1)
    return v

::routine p42_l_remove
    use arg l, x
    call p42_list l, 'remove'
    i = p42_l_where(l, x)
    if i = 0 then call p42_raise 'ValueError', 'remove: value is not in the list'
    l~delete(i)
    return .nil

::routine p42_l_reverse
    use arg l
    call p42_list l, 'reverse'
    n = l~items
    do i = 1 to n % 2
        t = l[i]
        l[i] = l[n + 1 - i]
        l[n + 1 - i] = t
    end
    return .nil

::routine p42_l_reversed
    use arg x
    a = p42_iter(x)
    r = .array~new
    do i = a~items to 1 by -1
        r~append(a[i])
    end
    return r

::routine p42_l_sort
    use arg l
    call p42_list l, 'sort'
    if p42_l_kind(l, 'sort') then s = l~copy~stableSortWith(.P42NumberOrder~new)
    else s = l~copy~stableSortWith(.P42TextOrder~new)
    do i = 1 to s~items
        l[i] = s[i]
    end
    return .nil

::routine p42_l_sorted
    use arg x
    l = p42_iter(x)~copy
    call p42_l_sort l
    return l

::routine p42_l_sum
    use arg x
    a = p42_iter(x)
    t = 0
    do i = 1 to a~items
        if \datatype(a[i], 'N') then call p42_raise 'TypeError', 'sum of a value that is not a number'
        t = t + a[i]
    end
    return t

::routine p42_m_num
    use arg x, what
    if x == .nil then call p42_raise 'TypeError', what 'of nil'
    if \datatype(x, 'N') then call p42_raise 'TypeError', what 'of a value that is not a number'
    return x

::routine p42_m_abs
    use arg x
    return abs(p42_m_num(x, 'abs'))

::routine p42_m_ceil
    use arg x
    call p42_m_num x, 'ceil'
    t = trunc(x)
    if t < x then t = t + 1
    return t

::routine p42_m_floor
    use arg x
    call p42_m_num x, 'floor'
    t = trunc(x)
    if t > x then t = t - 1
    return t

::routine p42_m_gcd
    use arg a, b
    if \datatype(a, 'W') | \datatype(b, 'W') then call p42_raise 'TypeError', 'gcd needs whole numbers'
    a = abs(a)
    b = abs(b)
    do while b \= 0
        t = a // b
        a = b
        b = t
    end
    return a

::routine p42_m_max
    r = p42_m_num(arg(1), 'max')
    do i = 2 to arg()
        if p42_m_num(arg(i), 'max') > r then r = arg(i)
    end
    return r

::routine p42_m_min
    r = p42_m_num(arg(1), 'min')
    do i = 2 to arg()
        if p42_m_num(arg(i), 'min') < r then r = arg(i)
    end
    return r

::routine p42_text
    use arg s, what
    if s == .nil then call p42_raise 'TypeError', what 'needs text, got nil'
    if \s~isA(.String) then call p42_raise 'TypeError', what 'needs text'
    return s

::routine p42_s_capitalize
    use arg s
    call p42_text s, 'capitalize'
    if s == '' then return s
    return s~left(1)~upper || s~substr(2)~lower

::routine p42_s_chr
    use arg n
    if \datatype(n, 'W') then call p42_raise 'TypeError', 'chr needs a whole number'
    if n < 0 | n > 127 then call p42_raise 'ValueError', 'chr outside 0-127 is not carried on Rexx'
    return n~d2c

::routine p42_s_count
    use arg s, sub
    call p42_text s, 'count'
    if sub == '' then return s~length + 1
    return s~countStr(sub)

::routine p42_s_endswith
    use arg s, p
    call p42_text s, 'endswith'
    if s~length < p~length then return 0
    return s~right(p~length) == p

::routine p42_s_find
    use arg s, sub
    call p42_text s, 'find'
    if sub == '' then return 0
    return s~pos(sub) - 1

::routine p42_s_isalpha
    use arg s
    call p42_text s, 'isalpha'
    if s == '' then return 0
    return s~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz') = 0

::routine p42_s_isdigit
    use arg s
    call p42_text s, 'isdigit'
    if s == '' then return 0
    return s~verify('0123456789') = 0

::routine p42_s_join
    use arg sep, items
    call p42_text sep, 'join'
    a = p42_iter(items)
    out = .MutableBuffer~new
    do i = 1 to a~items
        if i > 1 then out~append(sep)
        out~append(p42_text(a[i], 'join item'))
    end
    return out~string

::routine p42_s_ljust
    use arg s, width, fill = ' '
    call p42_text s, 'ljust'
    if s~length >= width then return s
    return s~left(width, fill)

::routine p42_s_lower
    use arg s
    return p42_text(s, 'lower')~lower

::routine p42_s_trim
    use arg s, chars, mode
    call p42_text s, 'strip'
    if chars == .nil then chars = ' ' || '090a0b0c0d'x
    i = 1
    n = s~length
    if mode \== 'T' then do while i <= n
        if chars~pos(s~subchar(i)) = 0 then leave
        i = i + 1
    end
    if mode \== 'L' then do while n >= i
        if chars~pos(s~subchar(n)) = 0 then leave
        n = n - 1
    end
    return s~substr(i, n - i + 1)

::routine p42_s_lstrip
    use arg s, chars = .nil
    return p42_s_trim(s, chars, 'L')

::routine p42_s_ord
    use arg c
    call p42_text c, 'ord'
    if c~length \= 1 then call p42_raise 'TypeError', 'ord needs one character'
    n = c~c2d
    if n > 127 then call p42_raise 'ValueError', 'ord above 127 is not carried on Rexx'
    return n

::routine p42_s_replace
    use arg s, old, new
    call p42_text s, 'replace'
    if old == '' then call p42_raise 'ValueError', 'replace of an empty text is not carried'
    return s~changeStr(old, new)

::routine p42_s_rjust
    use arg s, width, fill = ' '
    call p42_text s, 'rjust'
    if s~length >= width then return s
    return s~right(width, fill)

::routine p42_s_rstrip
    use arg s, chars = .nil
    return p42_s_trim(s, chars, 'T')

::routine p42_s_split
    use arg s, sep = .nil
    call p42_text s, 'split'
    a = .array~new
    if sep == .nil then do
        t = s~translate('     ', '090a0b0c0d'x)
        do i = 1 to t~words
            a~append(t~word(i))
        end
        return a
    end
    if sep == '' then call p42_raise 'ValueError', 'empty separator'
    start = 1
    do forever
        p = s~pos(sep, start)
        if p = 0 then leave
        a~append(s~substr(start, p - start))
        start = p + sep~length
    end
    a~append(s~substr(start))
    return a

::routine p42_s_splitlines
    use arg s
    call p42_text s, 'splitlines'
    t = s~changeStr('0d0a'x, '0a'x)~changeStr('0d'x, '0a'x)
    a = .array~new
    if t == '' then return a
    if t~right(1) == '0a'x then t = t~left(t~length - 1)
    start = 1
    do forever
        p = t~pos('0a'x, start)
        if p = 0 then leave
        a~append(t~substr(start, p - start))
        start = p + 1
    end
    a~append(t~substr(start))
    return a

::routine p42_s_startswith
    use arg s, p
    call p42_text s, 'startswith'
    if s~length < p~length then return 0
    return s~left(p~length) == p

::routine p42_s_strip
    use arg s, chars = .nil
    return p42_s_trim(s, chars, 'B')

::routine p42_s_upper
    use arg s
    return p42_text(s, 'upper')~upper

::routine p42_s_zfill
    use arg s, width
    call p42_text s, 'zfill'
    if s~length >= width then return s
    sign = ''
    if s~left(1) == '-' | s~left(1) == '+' then do
        sign = s~left(1)
        s = s~substr(2)
    end
    return sign || s~right(width - sign~length, '0')

::routine p42_send
    use arg obj, name, args
    fam = ''
    if obj == .nil then call p42_raise 'AttributeError', 'nil has no method' name
    if obj~isA(.String) then fam = 'S'
    else if obj~isA(.Array) then fam = 'L'
    else if obj~isA(.Directory) then fam = 'D'
    n = args~items
    select
        when fam == 'L' & name == 'append' & n = 1 then return p42_l_append(obj, args[1])
        when fam == 'D' & name == 'get' & n = 1 then return p42_d_get(obj, args[1])
        when fam == 'D' & name == 'get' & n = 2 then return p42_d_get(obj, args[1], args[2])
        when fam == 'L' & name == 'insert' & n = 2 then return p42_l_insert(obj, args[1], args[2])
        when fam == 'D' & name == 'items' & n = 0 then return p42_d_items(obj)
        when fam == 'S' & name == 'join' & n = 1 then return p42_s_join(obj, args[1])
        when fam == 'L' & name == 'remove' & n = 1 then return p42_l_remove(obj, args[1])
        when fam == 'S' & name == 'split' & n = 0 then return p42_s_split(obj)
        when fam == 'S' & name == 'split' & n = 1 then return p42_s_split(obj, args[1])
        otherwise nop
    end
    if fam \== '' then call p42_raise 'AttributeError', 'Plan42 library has no method' name 'with' n 'argument(s) for this value'
    obj~sendWith(name, args)
    if var('RESULT') then return result
    return .nil

::class P42NumberOrder
::method module_version class
    return '0.1-dev19'
::method module_lastChanged class
    return '2026-12-22'
::method compare
    use arg a, b
    if a < b then return -1
    if a > b then return 1
    return 0

::class P42TextOrder
::method module_version class
    return '0.1-dev19'
::method module_lastChanged class
    return '2026-12-22'
::method compare
    use arg a, b
    if a << b then return -1
    if a >> b then return 1
    return 0

::options digits 30
