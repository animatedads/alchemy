/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v16_python */
/* Plan42 1.6, python3 only: decorators on routines and methods (a static method takes no self), async and AWAIT, YIELD and YIELD_FROM, FORMAT_VALUE, WALRUS, IMPORT_FROM with an alias */
signal on syntax name p42_syntax
numeric digits 30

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

call p42_unresolved_impl 'unsupported Plan42 op: import_from'
call p42_unresolved_impl 'unsupported Plan42 op: import'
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

twice:
    procedure
    parse arg fn
    inner:
        procedure
        parse arg x
        call p42_unresolved_impl "routine inner: decorators have no classicrexx form"
        return fn(fn(x))
    return inner

inc:
    procedure
    parse arg x
    call p42_unresolved_impl "routine inc: decorators have no classicrexx form"
    return p42_add(x, 1)

count:
    procedure
    parse arg n
    do i = 0 to (3) - 1 by 1
        __p42_discard = p42_unresolved_impl("expr:yield")
    end
    got = p42_unresolved_impl("expr:yield")
    __p42_discard = p42_unresolved_impl("expr:yield_from")
    return ''

double:
    procedure
    parse arg x
    call p42_unresolved_impl "routine double: async has no classicrexx form"
    return (x * 2)

run:
    procedure
    call p42_unresolved_impl "routine run: async has no classicrexx form"
    return p42_unresolved_impl("expr:await")

main:
    procedure
    say inc(1)
    say p42_unresolved_impl("expr:attribute")
    say p42_unresolved_impl("expr:attribute")
    g = count(7)
    say p42_unresolved_impl("expr:list")
    say p42_method(asyncio, "run", run(), '')
    say "[" || (p42_unresolved_impl("expr:format_value")) || "] [" || (p42_unresolved_impl("expr:format_value")) || "] [" || (p42_unresolved_impl("expr:format_value")) || "]"
    if (p42_unresolved_impl("expr:walrus") > 3) then do
        say k
    end
    return ''
