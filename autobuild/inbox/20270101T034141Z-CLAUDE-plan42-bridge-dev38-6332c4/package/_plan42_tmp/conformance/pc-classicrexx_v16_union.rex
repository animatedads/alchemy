/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v16_union */
/* Plan42 1.6: a union -- zero-filled until stored to, one live member, copied with its live member, first member set by NEW, a pointer member */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/8VWy3LbIBT9FYa13KnTNm2977aTVbvodDJIunLIIGAAyQ+N/r0XISvY8ttNsjLc
   A/ec+0JuaA42M1w7riSd0QfB5Oc7Mv1wPyOMVBKtZDIhazBqUnAhIEej44JYpwxunEqIkkAEr4GU
   UKZgEpIpzRFbcPdEuLPbYMGNdf2OWHAkXZGfP34nSKcVlw6tAaQJLVVeCUBZ9fT+sRODRqlQMp39
   aWjBQeRhKVnpzzHE3Ur7JbqibTIg6Q7yN9kgD4x7LqVxbZ2psnBv7FyHg72X7lpEoF0E+k2EyYPk
   v5ioYIc9oSHUGW7Be0lVvoqF1JsLOWSCGX+/7vzMGsrM3ItGBoSs3aWQsKCt9wlLbfz5SKFKnyPL
   QFIzH0tYM+cMTysHg0VVTlchY+GEtXzexYtKwN1IMYTVQYJjdzDxEu6Xdwql74Sro+mLdCisu0HC
   CPrURpWNO3dUWAFFLJmN9F4ZxAFLWXmVhs+fYtb0tVj31Kz3tTgyHDudspcWH69VyOSJJnjFjJ5o
   ++nHrUqHbsLfy8UtrhCXvkUONqZCmZL5J9FBqQVz3lvDWtKkLT3cA9XpB/LkEH49PITfjg7hpU/v
   mTNSXTuZ4/Qsj6Rnf8TfzxmI8AW8VPU2M8tz86iKyD2qPUreB2LAX/ISbhN0xvRN91Vxuc/vOPXr
   ///pPrN/1rf2z8uflpJxufFmEObSi9TMsLILwB+1GjKE8Y8kbf8B3JGGfWUKAAA=
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

/* Plan42 struct/record declaration: Pair */
/* Plan42 struct/record declaration: Value_ */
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
    v = p42_unresolved_impl("expr:new")
    say p42_unresolved_impl("expr:attribute")
    call p42_unresolved_impl 'assignment to attribute'
    say p42_unresolved_impl("expr:attribute")
    call p42_unresolved_impl 'assignment to attribute'
    say (p42_unresolved_impl("expr:attribute") * p42_unresolved_impl("expr:attribute"))
    w = p42_unresolved_impl("expr:copy")
    call p42_unresolved_impl 'assignment to attribute'
    say (p42_unresolved_impl("expr:attribute")) || " " || (p42_unresolved_impl("expr:attribute"))
    u = p42_unresolved_impl("expr:new")
    say p42_unresolved_impl("expr:attribute")
    x = 9
    call p42_unresolved_impl 'assignment to attribute'
    call p42_unresolved_impl 'assignment to deref'
    say x
    z = p42_unresolved_impl("expr:new")
    say p42_unresolved_impl("expr:attribute")
    return ''
