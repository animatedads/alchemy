/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v16_python */
/* Plan42 1.6, python3 only: decorators on routines and methods (a static method takes no self), async and AWAIT, YIELD and YIELD_FROM, FORMAT_VALUE, WALRUS, IMPORT_FROM with an alias */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/91XXWvbMBT9K0JPG5jQNF3L8jDIWAuFlpasXRklGMWWHa2yZGQ5HwT/90my5diO
   P7L2bS+tLd2rc+7Vvec6e+jjxBMkloQzOIWPFLGLczAeXTog3skVZxPAGd1NgY89LpDkIlELQPBU
   EoYTgJgPIqwM/QR8QiCRSBKvWAESvSkTxkGCafDZASjZMc+4zF5mt08O+H17fffDLJgn92b+cO+A
   m4f5/ezJ/TW7e752wMvsbv780wG3948P8ydjAjZErpQbQJSgBDow4n5KseK/Hl+6OW+1yrgKDk5f
   95DiNaZwelaxDFLmSc6pdmcoKgzVaVP4hnFcrKq3jUBxArOFA3msXkkUcyHdQPAIZs7+cKAJjnBY
   szMmS+7vzOnlA97GAk4VnAgLXPtQgG7tMWskDtgeolRtFMnXQbCBzWJPYJmK3PZwj63AATsN2eRI
   bxd+hDEsrKs1c2CMBIo0gIpooXNhI29zM4jHjAtTuSEe7kNQ1Be1dFssigNZwdy24SHf1/GRcGVM
   zRolEguk414jmirXcTaU0IJlNS/eCVkpOqheJDmvJCGhvhOpbgorblD30mh9IFXGta7FVcmc6xJG
   pOva/RytxkMfqo88LYMlhaM0RikdTuP5cBpjwWMs5K6Sydx5IIR2+s0iXzdr3KMqz+r9Oy+Lg+HN
   YPvAXO4KMgeqkdK9HqY6ywfjCmZOo18ymg3Udgs7gqlfvhkPDWg0q/NWzqx9wIUrEAt1CJJ3O0wy
   x6BqEppzwSjk0nJSyaJI4GqtWvrtRyo1VeaNMKqyYf8rx6h2pRXUPBPlTrugUZLIOpCV9EbSilM8
   njLZ18kfEZ/3d01AkSntfPpUStDn6ZLiE6Sns8DKpumgM+4eDgV4qa0bRCT8F/YiZT3UB5q8S7s7
   6WqNtuzUYpzmY7vRaa6rH3IVXf6pzTCvdaJIKcgylfiEs0ttyw8eCOUiO5aaGqOKpNTKLJeikwja
   tupp5QGWV90Jz5up1tiHhm6KdXjaBwnD25z5f+PfIZGk9lWUYOYf3X/Ye/sfpNiqoC2l3fy27TxW
   N3t21Pu1gBrf1j1F3UlE/R+eP5PR+GL85WtlEkZIurY7kxh7PbNrdB7omoZLbeNxttbBqP2Bkbci
   8H143y4NnDcc1tX7AM4mevrWffU3AY5iiqS2eN2jbAFe90vz18sWbfdwpNTFpb61Xaf10x9lXJV2
   ZYI2B1QHa7T0DuVAsfkR1ETcICrSpLQK5fD4nZSJIAGsCTDpn1ULm2eoflXD7C88xkqpcg8AAA==
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

call p42_unresolved_impl "import_from has no ooRexx form"
call p42_unresolved_impl 'unsupported Plan42 op: import'
say p42_str(inc(1))
say p42_str(inc~__name__)
say p42_str(.Box~make(4)~value_)
g = count(7)
say p42_str(.array~of(next(g), next(g), next(g), next(g), g~send("in"), next(g)))
say p42_str(asyncio~run(run()))
say p42_str("[" || p42_str(p42_unresolved_impl("format_value has no ooRexx form")) || "] [" || p42_str(p42_unresolved_impl("format_value has no ooRexx form")) || "] [" || p42_str(p42_unresolved_impl("format_value has no ooRexx form")) || "]")
if (p42_unresolved_impl("walrus has no ooRexx form") > 3) then do
    say p42_str(k)
end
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

::routine twice
    use arg fn
    ::routine inner
        use arg x
        call p42_unresolved_impl "routine inner: decorators have no ooRexx form"
        return fn(fn(x))
    return inner

::routine inc
    use arg x
    call p42_unresolved_impl "routine inc: decorators have no ooRexx form"
    return p42_add(x, 1)

::routine count
    use arg n
    do i = 0 to (3) - 1 by 1
        __p42_discard = p42_unresolved_impl("yield has no ooRexx form")
    end
    got = p42_unresolved_impl("yield has no ooRexx form")
    __p42_discard = p42_unresolved_impl("yield_from has no ooRexx form")
    return .nil

::routine double
    use arg x
    call p42_unresolved_impl "routine double: async has no ooRexx form"
    return (x * 2)

::routine run
    call p42_unresolved_impl "routine run: async has no ooRexx form"
    return p42_unresolved_impl("await has no ooRexx form")

::class Box
::attribute v
::method init
    use arg v
    self~v = v
    return .nil
::method value_
    call p42_unresolved_impl "routine value: decorators have no ooRexx form"
    return (self~v * 2)
::method make
    use arg v
    call p42_unresolved_impl "routine make: decorators have no ooRexx form"
    return .Box~new(v)

::options digits 30
