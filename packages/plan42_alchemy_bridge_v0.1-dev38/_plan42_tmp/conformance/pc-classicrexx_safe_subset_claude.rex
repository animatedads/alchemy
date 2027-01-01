/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: SafeCSubsetDemo */
/* Plan42 safe C11 backend smoke sample. */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/6VVTY/aMBD9K5HPaFW6Pa3UQ0V76KFSJXpbITQ4k8TCX7Ud1FWU/96ZQCAs2TR0
   DxDseZ733syYNCLHKIPySTkrnsRPDfbTxyxCgdlqucx2IPdo8ywat0faNl7jg1gI4/JaIx1YE3K1
   rncR01c0jkLWUUrx9NwIC4Yh3399+7GmgPO0kM7GRIv04jmmVbc6gK5p2RwxWiUMoN9CPQvQvgLa
   2GHiRwnGgNi07aIRO5e/dOT4xwfOCKGM/DyKOYvqHidNBwgXrpiCoEzHSOGCgU4uknNIDKhQa5c1
   nKAVPdDVyddJsIITgXS1TT1DjlJDwAuLsjNsX4E+TNtTA29q1BhnmzSmPjdqtiOIUZV26EFjkQYi
   rtC3Qvo0eU6BoMoqzazDsm3bzUIUwZnZlbuY3gawJfchJvSzGWnfzQQ/tovOLXfhqmHnH/01SMrS
   AfZCi3ykgsRj3h7RUwB//7t+jD8LFLvLFKii03gzS0w8V8fkRNFvGir6vp0r8q3sHVeerzt9JN3z
   QTsRZCXOFWeho7dkTl20K5XMfMCI4YD5mOA3GjVv1MuEd476IxcXdcTtOwwVoPS4m+EI/BeBspnb
   T9VJOq1RHl8tcxu90lDnXKkvQVYElqnr+KuZnP777r1Z8WrSIZh4fRvv8UvzLSvMs5PEEeMeEmXg
   F+kZ806uHAuodZoks7XWvNHnv6dGHU+X7nTKgLL9qUBsynISDwHMls8PXqZ9oi7IdT3ubzhb9CgJ
   sXxYivYvcJZDHWUIAAA=
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

ITEMS = "alpha beta gamma"
parse arg __p42_arg_1
call main __p42_arg_1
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
    procedure expose ITEMS
    parse arg name
    say "hello " || (name)
    count = 0
    do i = 0 to (3) - 1 by 1
        say "i=" || (i)
        count = p42_add(count, 1)
    end
    __p42_words_1 = "a b c"
    do __p42_i_1 = 1 to words(__p42_words_1)
        item = word(__p42_words_1, __p42_i_1)
        if (item == "b") then do
            iterate
        end
        say "item=" || (item)
    end
    if (count >= 3) then do
        say "logic preserved"
    end
    else do
        say "logic failed"
    end
    if p42_in(name, "Claude Architect") then do
        say "in ok"
    end
    select
        when name = "Claude" then do
            say "matched Claude"
        end
        otherwise do
            say "matched default"
        end
    end
    return ''
