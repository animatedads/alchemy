/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: FullNodesRegina */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/6VWwY4aMQz9FZQzqkrb00p73K564YDa0wohz8Qw6WaSaZKhIDT/3jgkMLAzbNge
   0ODE9rOfHScHVmveSmQP7Hsr5VxztAvcCAVsyhRJ7OHlwBTUpPK8eHr6+WP+7Pd04+VSK+u84PYN
   bVtnvLAF2XrpcFSRwqEBOaLEKpRSs66bHlih+T6A4a4xZC9x7egbwXcJdQuGdfF/3ZJrIzaVG4cU
   yp0hv3TJ1qBrjWLdcpoguG4Lz0Xa160TisQGDNQr8mYJZRd9dnGHOPKL3s/R5aqHe5FZhFEJgWMp
   weBIpHnpzAJ5I5xdF6xPnS9eCa7PXjLOKdzkhp+UJn36wCfmPbFNe8VNyiAHXOqNKCeNQYtmi5xd
   +/WV8FHxfk5gNnawBiGyZcoFZOinWPlTRyQA/HNnt30L7YbS4uo/Mi2MfkU1lGaQxZrdPEA5QOLx
   RkGTw8idGGwnOI4CHV13A9Guja4zifuczNfarAyoDbWSddhk2s+6YyxZyl+7aciFUrtg8vQnEePb
   whsMNVjixmE9RE9O51xWpDhTGAv8obr6eB7fP6tvwh6onlDjoFLYHp8vjK6Pwv9KtuwXEqGs2Ilr
   wqS80vQdHYtclBlz8Vqr0ZYOum7prP/VxpeLgWwqCJPoTKdQHHe5fAY/lFLxu0cfHyr50e/AzEvA
   qYVKLSWWTui7CSZyA42Z0UMvOBYHU3YnqUkB51nrdRWYPWlXqO5wol/Z0EUApraXZ+6eOVmDK6vh
   m6ABR7H6xcWv+cfvHI5raKW7iaD8E4oW7vF7DCq+ZiiLEOLIA6UGod59nkTdMIT7L5Sw/uaRstWC
   BwjbYOnl2acZ6/4BZN47mhcKAAA=
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

GREETING = "hello"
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

double:
    procedure expose GREETING
    parse arg x
    return (x * 2)

main:
    procedure expose GREETING
    parse arg name
    n = 21
    say GREETING || " " || name
    if (double(n) = 42) then do
        say "logic preserved"
    end
    else do
        say "logic broken"
    end
    do i = 0 to (3) - 1 by 1
        say "i=" || ('' || i)
    end
    __p42_words_1 = "a b c"
    do __p42_i_1 = 1 to words(__p42_words_1)
        item = word(__p42_words_1, __p42_i_1)
        if (item == "b") then do
            iterate
        end
        say "item=" || item
    end
    d = "word=alpha pos=noun"
    say p42_index(d, "word")
    if p42_truthy(p42_in("a", "a b")) then do
        __p42_h1 = "in ok"
    end
    else do
        __p42_h1 = "in bad"
    end
    say __p42_h1
    select
        when "RUN" = "RUN" then do
            say "matched"
        end
        otherwise do
            say "default"
        end
    end
    return
