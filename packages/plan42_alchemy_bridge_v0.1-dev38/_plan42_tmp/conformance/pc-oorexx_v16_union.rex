/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v16_union */
/* Plan42 1.6: a union -- zero-filled until stored to, one live member, copied with its live member, first member set by NEW, a pointer member */
signal on syntax name p42_syntax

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

x = .P42Var~new
v = .Value_~new()
say p42_str(v~n)
v~n = 5
say p42_str(v~n)
v~pair = .Pair~new(2, 3)
say p42_str((v~pair~a * v~pair~b))
w = p42_copy(v)
v~pair~a = 10
say p42_str(p42_str(w~pair~a) || " " || p42_str(v~pair~a))
u = .Value_~new(.Pair~new(7, 8))
say p42_str(u~pair~b)
x~v = 9
u~ptr = .P42Ptr~new('cell', x, 0)
call p42_store u~ptr, 11
say p42_str(x~v)
z = .Value_~new()
say p42_str(z~pair~b)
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

::class P42Var
::attribute v
::method init
    expose v
    use arg v = .nil
::method module_version class
    return '0.1-dev19'
::method module_lastChanged class
    return '2026-12-22'

::class P42Ptr
::attribute kind
::attribute block
::attribute key
::method init
    expose kind block key
    use arg kind, block, key
::method module_version class
    return '0.1-dev19'
::method module_lastChanged class
    return '2026-12-22'
::method load
    expose kind block key
    if kind == 'elem' then do
        if key < 0 | key >= block~items then call p42_raise 'IndexError', 'Plan42 pointer outside its list'
        return block[key + 1]
    end
    if kind == 'attr' then return block~send(key)
    return block~v
::method store
    expose kind block key
    use arg value
    if kind == 'elem' then do
        if key < 0 | key >= block~items then call p42_raise 'IndexError', 'Plan42 pointer outside its list'
        block[key + 1] = value
    end
    else if kind == 'attr' then block~send(key || '=', value)
    else block~v = value
::method sameBlock
    expose kind block
    use arg other
    if other == .nil then return 0
    if \other~isA(.P42Ptr) then return 0
    if other~kind \== kind then return 0
    return other~block~identityHash == block~identityHash
::method '='
    expose key
    use arg other
    if \self~sameBlock(other) then return 0
    return other~key == key
::method '\='
    use arg other
    return \(self = other)
::method '=='
    use arg other
    return self = other
::method '\=='
    use arg other
    return \(self = other)
::method order
    expose kind key
    use arg other
    if \self~sameBlock(other) then call p42_raise 'TypeError', 'Plan42 pointers into different objects cannot be ordered'
    if kind \== 'elem' then call p42_raise 'TypeError', 'Plan42 pointers into different objects cannot be ordered'
    return key - other~key
::method '<'
    use arg other
    return self~order(other) < 0
::method '<='
    use arg other
    return self~order(other) <= 0
::method '>'
    use arg other
    return self~order(other) > 0
::method '>='
    use arg other
    return self~order(other) >= 0

::routine p42_ptr_check
    use arg ptr, what
    if ptr == .nil then call p42_raise 'ValueError', 'Plan42' what 'of nil'
    if ptr~isA(.P42Ptr) then return 1
    call p42_raise 'TypeError', 'Plan42' what 'of a value that is not a pointer'

::routine p42_deref
    use arg ptr
    call p42_ptr_check ptr, 'dereference'
    return ptr~load

::routine p42_store
    use arg ptr, value
    call p42_ptr_check ptr, 'store'
    ptr~store(value)
    return .nil

::routine p42_ptr_offset
    use arg ptr, count
    call p42_ptr_check ptr, 'offset'
    if ptr~kind \== 'elem' then do
        if count = 0 then return ptr
        call p42_raise 'TypeError', 'Plan42 pointer arithmetic needs a pointer into a list'
    end
    return .P42Ptr~new('elem', ptr~block, ptr~key + count)

::routine p42_ptr_diff
    use arg a, b
    call p42_ptr_check a, 'difference'
    return a~order(b)

::class P42Record
::method module_version class
    return '0.1-dev19'
::method module_lastChanged class
    return '2026-12-22'
::method p42_fields
    return .array~new

::routine p42_copy
    use arg value
    if value == .nil then return value
    if value~isA(.P42Record) then do
        new = value~class~new
        if value~hasMethod('P42_LIVE') then do
            if value~p42_live \== .nil then new~p42_set(value~p42_live, p42_copy(value~p42_value))
            return new
        end
        do f over value~p42_fields
            new~send(f || '=', p42_copy(value~send(f)))
        end
        return new
    end
    if value~isA(.Array) then do
        new = .array~new
        do i = 1 to value~items
            new~append(p42_copy(value[i]))
        end
        return new
    end
    return value

::routine p42_value_assign
    use arg old, value
    same = 0
    if old \== .nil then do
        if value \== .nil then do
            if old~isA(.P42Record) then do
                if value~isA(.P42Record) then do
                    if old~class~id == value~class~id then same = old~identityHash \== value~identityHash
                end
            end
        end
    end
    if \same then return p42_copy(value)
    if old~hasMethod('P42_LIVE') then do
        old~p42_live = .nil
        old~p42_value = .nil
        if value~p42_live \== .nil then old~p42_set(value~p42_live, p42_copy(value~p42_value))
        return old
    end
    do f over old~p42_fields
        old~send(f || '=', p42_copy(value~send(f)))
    end
    return old

::class P42Union subclass P42Record
::method module_version class
    return '0.1-dev19'
::method module_lastChanged class
    return '2026-12-22'
::attribute p42_live
::attribute p42_value
::method init
    self~p42_live = .nil
    self~p42_value = .nil
    if arg() > 0 then self~p42_set(self~p42_fields[1], arg(1))
::method p42_get
    use arg name
    if self~p42_live == .nil then do
        self~p42_live = name
        self~p42_value = self~p42_default(name)
    end
    else if self~p42_live \== name then raise syntax 93.900 array('Plan42 union' self~class~id || ': member' name 'read while' self~p42_live 'is the live member')
    return self~p42_value
::method p42_set
    use arg name, value
    self~p42_live = name
    self~p42_value = value

::class Pair subclass P42Record
::attribute a
::attribute b
::method p42_fields
    return .array~of("a", "b")
::method init
    use arg a1 = .nil, a2 = .nil
    if a1 == .nil then self~a = 0
    else self~a = a1
    if a2 == .nil then self~b = 0
    else self~b = a2

::class Value_ subclass P42Union
::method p42_fields
    return .array~of("PAIR", "PTR", "N")
::method p42_default
    use arg name
    if name == "PAIR" then return .Pair~new
    if name == "PTR" then return .nil
    if name == "N" then return 0
    return .nil
::method pair
    return self~p42_get("PAIR")
::method 'PAIR='
    use arg value
    self~p42_set("PAIR", value)
::method ptr
    return self~p42_get("PTR")
::method 'PTR='
    use arg value
    self~p42_set("PTR", value)
::method n
    return self~p42_get("N")
::method 'N='
    use arg value
    self~p42_set("N", value)

::options digits 30
