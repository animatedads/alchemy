/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v15_python */
/* Plan42 1.5, python3 only: SPREAD in arguments and displays, parameters that take the rest of the arguments, SLICE_STEP, RAISE_VALUE with a cause */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/7VWyW7bMBD9FYLHVCniLC3iW9D6EDSHIG5zKQJhLI1j1jQpkFQSIdC/l6SWSIoo
   G11OojjbmzczJF9pijpRLDNMCjqntxzE+SmZfbyISFaYjRRnRApezMny9m5x9ZUwQUA95jsURhMQ
   KUmZzjgU2uqDgh0aVJqYDRhiYIt2hUShNkSu/bo1jsjy5vrLIl5+X9xG5O7qermI769ufizIMzMb
   AiSBXCON6E6mOUeL7Wl2EVeY7K6QFjid/3ylK5kWfiFsdKtmrFRmdpFiwkE5F0/AcytqVdZM6Vbt
   CRQty6jjyG+D1uzRRTIWMpraceuJ49p0PPa91WtIU7ut2OOmq/rSD1w+RJSJjtyxNeZtLVWMkGw8
   CuUdOdT4kql9QBSaXAnqQjVq0gBvVJXMDROOKF/CeMtEqp1PD8W7shw4b17uaG8p9CoPPfoaRA1F
   A6r8ZwRkIkUCZoQwjdmgViGDJvKAE+m7W48F5SjeAIDPyEgX03QCvaePwwqD9KW4hpwbz6DDPq87
   ijM7G571uovosY8xIL1BO6fbZ0d7VDmxf24Q+1WouWwYqgz71Wi6Tk+MhQW202+t/w7ozHkcF52G
   RWdh0XlYdBEWfXIVqEW2VGW3/S1Tutd97/Lull1nCiGlrb8EuIvTVLKZj0bdbme5oaPxAoydnHS1
   /4rgftKDDCbY/2/JUfDM+fbU3Sar+rBtq4D1h6pytc3RUdfE3gyK1Qf7FosJL1uXwJ5Qs7IlIWWJ
   65ggJ9VET3Cyr4S9esvVr/09yFmC9XkTLv7B9b4c75ORTA4GF2vjC+o/B2AcibVWchc2PXeW/xbN
   sR2lSUpn5X5qQm2/SuzZ/oeoRqK2Z3T11Dlg8LYTR9Y3LBZKSc/aoYO8mmypz+Fg906jDVddg8A0
   xpWpM7R3c7IZvtHaaRIpvkwVadgYPpPh5ug7Aow9Qla5wXanCjYsgIVoimyQTPO2wjeijSq6V/8O
   mAjc/C7XB6eqM0ys2L6iafkbZUCll2ILAAA=
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

xs = .array~of(1, 2, 3, 4, 5, 6)
say p42_str(total(p42_unresolved_impl("spread has no ooRexx form")))
say p42_str(total(100, p42_unresolved_impl("spread has no ooRexx form"), 3))
say p42_str(p42_unresolved_impl('keyword arguments: label'))
say p42_str(.array~of(0, p42_unresolved_impl("spread has no ooRexx form"), 9))
say p42_str(p42_unresolved_impl("slice_step has no ooRexx form"))
say p42_str(p42_unresolved_impl("slice_step has no ooRexx form"))
say p42_str(p42_unresolved_impl("slice_step has no ooRexx form"))
signal on syntax name p42_try_catch_1
call p42_unresolved_impl "raise_value has no ooRexx form"
signal off syntax
signal p42_try_end_3
p42_try_catch_1:
    signal off syntax
    e = condition('O')
    say p42_str(p42_index(e~args, 1))
    signal p42_try_end_3
p42_try_end_3:
    nop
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

::routine total
    use arg first, rest
    call p42_unresolved_impl "variadic parameter: rest"
    t = first
    do x over p42_iter(rest)
        t = p42_add(t, x)
    end
    return t

::routine label
    use arg name, sep = "-", options
    call p42_unresolved_impl "variadic parameter: options"
    return name || sep || p42_str(p42_len(options))

::options digits 30
