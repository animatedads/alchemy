/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v15_memory */
/* Plan42 1.5: ALLOC of records and of numbers, a linked list built and walked through pointers, FREE (also of nil) */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/71XS4/TMBD+K5FPIFWIXXaF6A2h5bQCxBWtVk48aQ2ObWxnH6ry3xk7SesmTtIu
   glMde17ffDNjd0cY2MJw7biSZE2+CSqvLrOLN9fr7OPt7ddPmSozA4UyzGZUMv8p6yoHY1cZzQSX
   v4Dhj3VZXnPhgswjFX7XbY2qN9tMKy5dUPj8/eYme0WFVcEOF6/JilSK1QLQ98PF9X0FlTLPuCsV
   BkbWP3ak5CBYu5S0CoJU1IAy7ln7T7ROmtX+VMKTOxxqZ0hzt+oPv6BZPFQa19aZumhVc8WeYw+y
   l2FQCGq8Sut0vSOFqtEhLoKA4AiNioPARdOpUiFUcQgkeG68s/bUWr7xbhw1Gwj2BuhU/nPvhYGB
   Evc8mvU4ygdqvOnOsnOG57VDb1HUQ+OR2mJEXUb/SUBboGwUDzzpabPd2oCrjYy51bXd9pJYeY5L
   j1RTQytfPr2rNoK7FO1xMAnmwz5WbRvkXjmdvWN3qI37dspZC2xHBJRx4nkKeFX7ajN8s52rwreN
   z0w4LLASvUaXki5R4bw0qjqhlEtl7g2Vm9B0alrhKhBsQuRRRzrlgtRsXkfG3jaRCT2jPldJSyT1
   oe2NDRg4Cj1mgTIWs3B27+qlVplpzKA8hH9yky57xsIolGSJdOhUKiT8HhVk1yXtx+OWCyBxY7e9
   gL8Lqc5flNtEJYxBHkq7ouG+gEoL6rz+jjbZLm/2ALFxdH10xxQghH35HXE1cUeEm2xuIKdAq7K0
   MOPssneG8ved8DBjR3jalDWLDfq+maR0hpyEq47n/wnu7+gX1Lq5ebYQ9LuXMnJeYSSC7fO9wOyH
   I2YHM2BkLwLDeFkmxmKS82Fuh5exgdkknzv2ThsKnYnSAJxi4eTLP4GpNTE9a8fvg7PH7TSWFCNJ
   +Yk3T18b6fpBnAKoBTbqofPhLqHlZfwGrCiXM2/AOy9qNRR4jP9xSPMHNT09JwANAAA=
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

head = .nil
do i = 1 to (4) - 1 by 1
    head = push_(head, (i * 10))
end
total = 0
p = head
do while (p \== .nil)
    total = p42_add(total, p42_deref(p)~value_)
    p = p42_deref(p)~next
end
say p42_str(p42_str(total) || " " || p42_str(p42_deref(head)~value_))
cells = p42_alloc("int", 4)
call p42_store p42_ptr_offset(cells, 2), 7
say p42_str(p42_str(p42_deref(cells)) || " " || p42_str(p42_deref(p42_ptr_offset(cells, 2))))
last = p42_ptr_offset(cells, 3)
call p42_store last, 9
say p42_str(p42_ptr_diff(last, cells))
do while (head \== .nil)
    rest = p42_deref(head)~next
    call p42_free head
    head = rest
end
call p42_free cells
call p42_free .nil
if (head == .nil) then do
    say p42_str("released")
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

::routine p42_alloc
    use arg typ, count
    if count < 0 then call p42_raise 'ValueError', 'Plan42 alloc of a negative count'
    return .P42Ptr~new('elem', p42_filled(count, typ), 0)

::routine p42_free
    use arg ptr
    if ptr == .nil then return .nil
    ok = 0
    if ptr~isA(.P42Ptr) then if ptr~kind == 'elem' then ok = ptr~key = 0
    if \ok then call p42_raise 'TypeError', 'Plan42 free of a pointer that alloc did not give'
    ptr~block~empty
    return .nil

::routine p42_filled
    use arg count, typ
    a = .array~new
    do i = 1 to count
        select
            when typ == "Node" then a~append(.Node~new)
            when typ == 'int' | typ == 'float' | typ == 'bool' then a~append(0)
            when typ == 'str' then a~append('')
            otherwise a~append(.nil)
        end
    end
    return a

::routine push_
    use arg head, value_
    n = p42_alloc("Node", 1)
    p42_deref(n)~value_ = value_
    p42_deref(n)~next = head
    return n

::class Node subclass P42Record
::attribute value_
::attribute next
::method p42_fields
    return .array~of("value_", "next")
::method init
    use arg a1 = .nil, a2 = .nil
    if a1 == .nil then self~value_ = 0
    else self~value_ = a1
    if a2 == .nil then self~next = .nil
    else self~next = a2

::options digits 30
