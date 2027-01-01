/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v16_blocks */
/* Plan42 1.6: BLOCK and LEAVE -- directly, from two loops deep, from a block inside, of the same name, and with a RETURN through a block */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/81XTW/bMAz9K4LO7tBkaw65bUNOK7qh2HYZgkKxaEerLLmSnLYL/N9HuXb8ETtJ
   hwXuJXEk8vGRjzSYLeVgQyNSJ7Sic/pNMvVhSibvZnPy6frr5y+EKU6uFx9/LsjFBeHCQOjkc0Ai
   oxPiHjWRWqeWcIC0PGRkJXV4T4SygkNAdETcGohlCRCFH0EB+SjcGk1vF99/3N6ggdFZvK58aUAT
   zTMJyGgzmd0VhxZPlUa6dP5rS1eaPw88wFNq6HxLdYruUjgwTKLvhsnMA65ETPPg5daAy4yi+TKg
   oVbce0mInP/2VNHiiZamG2Z2brHDUyPitRuOM80raxGhY4NfifxQIUtgGzgLh0mXw5HS2IRJ2Vec
   LuUXlU5ATAQ/gGfFH6ggsQGcUP5nygxLvMqY+LKvck67IkjhxyGUzEAdc4jLZd7CKoyYtSJWaOOY
   icE1sHdgHS1asZt6MM5PEsSTKLFYpwOCsVhdYm0asrBhmY/FQxHTzLX7/cBDCbc6PgqdhEVf8CST
   zWRL098t08oWHo7XZdYdn9F6Bgvi362HmruEjLS5M0zFfiCcHna4yoOCiq/PWeHFqH3dbuzVmRr7
   DbxLkB+Y/TGqxkWp+rZOfhTeVx1RWsz/szB96Y/8su2m/5akmZ5JmMoFs7D1wOyFf++DF1eh30OC
   3U5Qbgr/jjw9G/Lk9ciDbdrTokfWK6UdMcDCNfC9SLWQ5tVrW9GUpOit02Hrm4QJdWCvW3pTm0KI
   1/hPg+Z/AVYe2HGGDAAA
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

total = 0
do label p42_blk_a
    total = p42_add(total, 1)
    leave p42_blk_a
    total = p42_add(total, 100)
end
say p42_str(total)
do label p42_blk_b
    do i = 0 to (5) - 1 by 1
        do j = 0 to (5) - 1 by 1
            if ((i * j) = 6) then do
                leave p42_blk_b
            end
            total = p42_add(total, 1)
        end
    end
    total = p42_add(total, 1000)
end
say p42_str(total)
do label p42_blk_outer
    do label p42_blk_inner
        total = p42_add(total, 1)
        leave p42_blk_outer
    end
    total = p42_add(total, 500)
end
say p42_str(total)
do label p42_blk_outer
    do label p42_blk_inner
        leave p42_blk_inner
        total = p42_add(total, 500)
    end
    total = p42_add(total, 2)
end
say p42_str(total)
say p42_str(size(3))
say p42_str(size(2))
say p42_str(size(1))
do label p42_blk_r
    do label p42_blk_r
        leave p42_blk_r
        say p42_str("not reached")
    end
    say p42_str("inner left")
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

::routine size
    use arg x
    do label p42_blk_q
        if (x > 2) then do
            return "big"
        end
        if (x > 1) then do
            leave p42_blk_q
        end
        return "small"
    end
    return "mid"

::options digits 30
