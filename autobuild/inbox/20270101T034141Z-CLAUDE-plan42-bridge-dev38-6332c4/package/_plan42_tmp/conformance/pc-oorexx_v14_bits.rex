/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v14_bits */
/* Plan42 1.4: bitwise operators (unbounded and fixed width), wrap, C truncating division and remainder, exact whole numbers */
signal on syntax name p42_syntax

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

say p42_str(p42_bits('and', 12, 10, '', 1))
say p42_str(p42_bits('or', 12, 10, '', 1))
say p42_str(p42_bits('xor', 12, 10, '', 1))
say p42_str(p42_bits('not', 5, '', '', 1))
say p42_str(p42_bits('shl', 1, 40, '', 1))
say p42_str(p42_bits('shr', -17, 2, '', 1))
say p42_str(p42_bits('and', -6, 255, '', 1))
say p42_str(p42_bits('not', 0, '', 8, 0))
say p42_str(p42_bits('shl', 200, 1, 8, 0))
say p42_str(p42_bits('shl', 100, 1, 8, 1))
say p42_str(p42_wrap((4294967295 + 1), 32, 0))
say p42_str(p42_wrap((0 - 1), 16, 0))
say p42_str(p42_wrap(40000, 16, 1))
say p42_str(p42_trunc_div(-7, 2))
say p42_str(p42_trunc_mod(-7, 2))
say p42_str(p42_trunc_div(7, -2))
say p42_str(p42_trunc_mod(7, -2))
say p42_str(p42_floordiv(-7, 2))
say p42_str(p42_mod(-7, 2))
say p42_str((4294967295 + 1))
say p42_str((123456789 * 1000))
flags = 15
flags = p42_bits('or', flags, p42_bits('shl', 1, 6, '', 1), '', 1)
say p42_str(flags)
if (p42_bits('and', flags, 64, '', 1) \= 0) then do
    say p42_str("bit 6 set")
end
else do
    say p42_str("bit 6 clear")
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

::routine p42_bits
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

::routine p42_wrap
    parse arg n, width, signed
    numeric digits 60
    if \datatype(n, 'W') then call p42_raise 'TypeError', 'wrap of a value that is not a whole number'
    m = 2 ** width
    r = n // m
    if r < 0 then r = r + m
    if signed \== 0 & r >= m / 2 then r = r - m
    return r

::routine p42_trunc_div
    parse arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'trunc_div by zero'
    return a % b

::routine p42_trunc_mod
    parse arg a, b
    if b = 0 then call p42_raise 'ZeroDivisionError', 'trunc_mod by zero'
    return a // b

::options digits 30
