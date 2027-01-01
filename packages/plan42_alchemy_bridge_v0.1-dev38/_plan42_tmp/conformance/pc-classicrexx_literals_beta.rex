/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: ConformanceLiterals */
/* dev9 regression (Claude (Opus 5.5)): boolean literals (G4 crash in the in-process Python generator), line ends inside strings, embedded quotes, dict index, list membership, a call nested in a format argument. */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/61UTY8aMQz9K24uCxJFWqmrqkg97aGXSu0dUBUSw0w3k6SJBxah+e91wgDTMrPb
   RT3l69l+frF9EBqjCqWn0lkx49P2EwTcBIyRb2D0aGStEUbffB3hYfowHs9g5ZxBacGUhEGaCKMv
   H0AFGQsoLVCBvLz3wSl2At/3VLCjDVrGkgvjCdtZBLQ6Mi6W7D1SKO0mTgCrFWqNGn7VjpAvdKmI
   URqfk1kkqBIkxKL0E5CgpDFgMRKbcGgJaxcqSSDDpq7Q0lRMROV0bZBze3Q2P1uFX1vm/GwdKyBm
   84NYOb3PG3z2QcwOwuCa0mpllewT2nnebGUQTbtXzipJ/BLKTTGMPsEDUh2saJaTE452pcITNria
   WBw+ehlklXixo2Uz6bBr7fZ4jqBRGRmSFe19eksfxKetNDUmShnV/tYQikKNTQrU+rfuv7pfs9pH
   /1cy95tzTVysRWIH7uksO+vka8o68g/oju4dXbr/VK7FzcEz91ei53vrqKvLlZJ/lELL6C1EcuM4
   iwubd7RzV5Te6DHKPSxE7ja9ECCthrvIvWjwrs91m5EeLI3Ur6+Xxt+op6RN6kVeP7JC3Sxy8/9r
   OscvWv3sqK97qyE77Unwpvo4zqSXqkM5Y1AdZ+yQzzTeLk7nQhpfSL5YIck0AgQbVJ3Edi4M5Ja2
   yCX746ZsuIhhOKO+0uVpG9NKl8N8mObJSZrdaW62I+80Cc/9cRzliSVW3kg6Qz4fqHnXx62NWEmW
   4IWBmhktk0H0qBh0P70XzW+khtpTCgcAAA==
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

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

twice:
    procedure
    parse arg s
    return s || s

main:
    procedure
    parse arg word_
    yes = 1
    no = 0
    if p42_truthy(yes) then do
        say "true ok"
    end
    if (\ no) then do
        say "false ok"
    end
    say ("line one" || '0a'x || "line two")
    say "say ""quoted"" and 'single'"
    d = "k=v n=7"
    say p42_index(d, "k")
    if p42_in(word_, "alpha beta") then do
        say "member"
    end
    else do
        say "not member"
    end
    say "twice=" || (twice(word_)) || "!"
    return ''
