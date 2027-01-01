/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v14_bits */
/* Plan42 1.4: bitwise operators (unbounded and fixed width), wrap, C truncating division and remainder, exact whole numbers */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/71XwY7iMAz9lSinXams2k4pQ6/7A3MfIRQaA5FC0klSYIX67+t0obAMTAuFORHq
   2O/Zr07cHeVgcyMKJ7SiGX2TTCUxiX4lGZkJtxEWiC7AMKeNJT9KNdOl4sAJU5zMxRZXG8Hd8mdA
   NoYVAflNnClVzpxQC8LFWlgMXO82sGICfU1AYMtyRzZLLYGocjUDY2lAV5qXEpDEOkqmCO6fKY38
   aPa+ozPN/9QL2BaGZjsqYe78ry7QRQqHJCV6rJksMUgUV8E/E0aaIj6ajFgsv3IJq4OPLl1ROloF
   98Fp851o2/5wTSyl3dHnWqxhD+YHT7uU7aSTHjUaRKMjVocCxT2g0pvftXg4vEEPKxYKOM3mTFpo
   lSfEwHVT0uz17pziMLxJKi/sGc3eHKIeHPAU6kahG5UkHifjdBSPh4dQjHc5UhqR/elIr5XoJe5N
   8FipcvYwXlHagde11g2P6p2B/KfNlxgtfdd0eH3nTPG6eW6fn+HhhfVUvHvSGzwOr1N6g4fUcy61
   Nt8n37OF631a3DERvCTDdPQ6blIsuxyYvkcvYCq2gloVtvBDWG3mkEtmoH06iPzNtjcy63sebY6Z
   BbiTmE2QQ16XMNfM0Otz1SMnjbSqqtNqt7E5KdanwfQygk+ApMSC+xRkEtBc49RwktMtVek0cKRJ
   I7SCj/b99XsBeBlMb8svl3ChTJP9fzGv1/us/PfAISmDW4Xyr1fBDFv5mX/it9oCcjTjBwmt/gKU
   iCwjrQwAAA==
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

p42_bits:
    procedure
    parse arg kind, a, b, width, signed
    numeric digits 40
    if \datatype(a, 'W') | (b \== '' & \datatype(b, 'W')) then call p42_raise 'TypeError', 'bitwise operation on a value that is not a whole number'
    if abs(a) >= 2 ** 126 then call p42_raise 'OverflowError', 'bitwise operand too large'
    select
        when kind == 'and' then r = c2d(bitand(d2c(a, 16), d2c(b, 16)), 16)
        when kind == 'or' then r = c2d(bitor(d2c(a, 16), d2c(b, 16)), 16)
        when kind == 'xor' then r = c2d(bitxor(d2c(a, 16), d2c(b, 16)), 16)
        when kind == 'not' then r = -a - 1
        otherwise do
            if b < 0 then call p42_raise 'ValueError', 'shift by a negative count'
            if kind == 'shl' then do
                if width == '' & b > 100 then call p42_raise 'OverflowError', 'shift result too large'
                if b > 126 then r = 0
                else r = a * 2 ** b
            end
            else do
                if b > 126 then b = 126
                r = a % (2 ** b)
                if a < 0 & r * (2 ** b) \= a then r = r - 1
            end
        end
    end
    if width \== '' then return p42_wrap(r, width, signed)
    if abs(r) >= 2 ** 126 then call p42_raise 'OverflowError', 'bitwise result too large'
    return r

p42_wrap:
    procedure
    parse arg n, width, signed
    numeric digits 60
    if \datatype(n, 'W') then call p42_raise 'TypeError', 'wrap of a value that is not a whole number'
    m = 2 ** width
    r = n // m
    if r < 0 then r = r + m
    if signed \== 0 & r >= m / 2 then r = r - m
    return r

p42_trunc_div:
    procedure
    parse arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'trunc_div by zero'
    return a % b

p42_trunc_mod:
    procedure
    parse arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'trunc_mod by zero'
    return a // b

main:
    procedure
    say p42_bits('and', 12, 10, '', 1)
    say p42_bits('or', 12, 10, '', 1)
    say p42_bits('xor', 12, 10, '', 1)
    say p42_bits('not', 5, '', '', 1)
    say p42_bits('shl', 1, 40, '', 1)
    say p42_bits('shr', -17, 2, '', 1)
    say p42_bits('and', -6, 255, '', 1)
    say p42_bits('not', 0, '', 8, 0)
    say p42_bits('shl', 200, 1, 8, 0)
    say p42_bits('shl', 100, 1, 8, 1)
    say p42_wrap((4294967295 + 1), 32, 0)
    say p42_wrap((0 - 1), 16, 0)
    say p42_wrap(40000, 16, 1)
    say p42_trunc_div(-7, 2)
    say p42_trunc_mod(-7, 2)
    say p42_trunc_div(7, -2)
    say p42_trunc_mod(7, -2)
    say p42_floordiv(-7, 2)
    say p42_mod(-7, 2)
    say (4294967295 + 1)
    say (123456789 * 1000)
    flags = 15
    flags = p42_bits('or', flags, p42_bits('shl', 1, 6, '', 1), '', 1)
    say flags
    if (p42_bits('and', flags, 64, '', 1) \= 0) then do
        say "bit 6 set"
    end
    else do
        say "bit 6 clear"
    end
    return ''
