/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: v14_objects */
/* Plan42 1.4: instance test, dynamic attributes, class of a value, call to the parent class's method, unpacking, for_each over several variables */
signal on syntax name p42_syntax

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/61Y3Y6bPBB9Fcs3vUGRtt9eRepFpX2AqvruqhVyYEjcBRvZZuk24t07NjgYwl82
   kaIANp45c3w8HnOmKehE8dJwKeie/siZeP5KnnbPe8KFNkwkQAxoE5H0Q7CCJ4QZo/ihwsaIJDnT
   msiMMPLO8gqwheU5MZKYE5CSKRCmfemLJgWYk0wjUomSJW9cHCOSSRUDS05EvoMiGvCf5WhKcXbI
   QdOIFjKtckBk70/PsTz8hsTYZiERN93/OtPWant/kOmHu5EljkCv/CjwZcPUEQy2aMizHUYB2Ojw
   0v2Zuuc97ZrdSARAm+Y18n1xzAU3cez7W5/4hBGywvp2pmk34LWJAizwp1TWjxuZc2ND7P3T3W5H
   m86uAlMpQQPPugT2tuZ22l8OmQmv3mLAQR9sd59IkTCDPYofT2YBNdHsQxMkaXYgcm4RToRy+D2C
   M4Wki7WZp6YV7gHW2enHfBe8cHG0oK0w2wGoU4fWMjmpKM9qF9a8bOZVo6sSVGwXyCVKZ9X6XBIs
   LrfkTU9I9tLxCNFG3txN6q2lzO6Xbz/gRR6nZyecvH6+fNsQsxeIt5QC2lKDRX+Zxpm4fsKffl6u
   ur9axC2+AWQBtVXsBUGZMy7uQPH/CbMkDZ0NBXzxN1Ln9CIZrLt0adF1j7IyZWXo5xwMYt/mZKvo
   UnkkXBMm8OfoGNuyhEmRWhPXxK3TwHXs976+LbsJYgvMoSQIdwvCTkfbSBxBhFxDfDs2Ic08vs+E
   LQXYasDUst31cY9ej/xXF7pfy58l4TOAT0yTLu8tAG2BzBoJDKyLCz3GtoS6B3GNaeEewP342/De
   JDMh53GGgXszK5hd9zbIuHcOKZ5IZClkrMrNIn7hHD6QyyVgj9SY9n6CvWba7n/N9RQEdcW6q8tp
   4J6Ebj5KsPnoZTlT+kp2BHcSlzUZB7UJ12Fxel1ttNXTjRL3uG0efXlcFvVmv6/ubg9nZFhf3E3K
   fAQhL+6+PRVeil+3L2RcaXuo0OACfg3kjG6LpdrpaaV667rQ/GAFjA5LHsC17NN0gr0O54i98aq4
   L9x5V9EC7PmI24oOrythH7bFiSf6wh0EETBu3Ma+fmYNOR+aTRnCw+GBOz6CUgd99XYUHFHUzZQY
   sbwIq/E1bSFX8+pCokZs98VyqSADpSDd2Z4diKrAweZygOQINq50n0v99xFnXjmRWDLqmUOaJ0+E
   3zUeQ55ovj2GvMWFGc3vU0NOow2z1O7f83mqlptn6i8vb5kj0c1Rb68ISliF5HEB4UHYvYqH5QS7
   8dsbbf4B5PW4QJgTAAA=
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

d = .Dog~new("Rex", 2)
plain = .Animal~new("Thing")
say p42_str(d~describe())
say p42_str(plain~describe())
if p42_truthy((d~isA(.Animal))) then do
    say p42_str("dog is an animal")
end
if p42_truthy((plain~isA(.Dog))) then do
    say p42_str("animal is a dog")
end
else do
    say p42_str("animal is not a dog")
end
if p42_truthy((plain~isA(.Dog) | plain~isA(.Animal))) then do
    say p42_str("one of two classes")
end
if p42_truthy(d~hasMethod("tricks")) then do
    say p42_str("has tricks")
end
if p42_truthy(d~hasMethod("wings")) then do
    say p42_str("has wings")
end
else do
    say p42_str("no wings")
end
say p42_str(p42_getattr(d, "name"))
say p42_str(p42_getattr(d, "wings", "none"))
call p42_setattr d, "tricks", 3
say p42_str(d~tricks)
if (d~class == .Dog) then do
    say p42_str("type is Dog")
end
else do
    say p42_str("type is not Dog")
end
if (d~class == .Animal) then do
    say p42_str("type is Animal")
end
else do
    say p42_str("type is not Animal")
end
__p42_u1 = p42_unpack(.array~of(1, 2), 2)
first = __p42_u1[1]
second = __p42_u1[2]
say p42_str(p42_add(first, second))
__p42_u2 = p42_unpack(.array~of(second, first), 2)
first = __p42_u2[1]
second = __p42_u2[2]
say p42_str(p42_str(first) || " " || p42_str(second))
do __p42_e3 over p42_iter(p42_l_enumerate(.array~of("a", "b")))
    __p42_u3 = p42_unpack(__p42_e3, 2)
    i = __p42_u3[1]
    w = __p42_u3[2]
    say p42_str(p42_str(i) || " " || p42_str(w))
end
do __p42_e4 over p42_iter(p42_l_zip(.array~of(1, 2, 3), .array~of("one", "two")))
    __p42_u4 = p42_unpack(__p42_e4, 2)
    n = __p42_u4[1]
    w = __p42_u4[2]
    say p42_str(p42_str(n) || "=" || p42_str(w))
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

::routine p42_getattr
    use arg obj, name, default
    if obj~hasMethod(name) then return obj~send(name)
    if arg(3, 'E') then return default
    call p42_raise 'AttributeError', name

::routine p42_setattr
    use arg obj, name, value
    obj~send(name || '=', value)
    return .nil

::routine p42_unpack
    use arg value, count
    items = p42_iter(value)
    if items~items \= count then call p42_raise 'ValueError', 'unpack needs' count 'values, got' items~items
    return items

::routine p42_l_enumerate
    use arg x, start = 0
    a = p42_iter(x)
    r = .array~new
    do i = 1 to a~items
        r~append(.array~of(start + i - 1, a[i]))
    end
    return r

::routine p42_l_zip
    use arg x, y
    a = p42_iter(x)
    b = p42_iter(y)
    r = .array~new
    do i = 1 to min(a~items, b~items)
        r~append(.array~of(a[i], b[i]))
    end
    return r

::class Animal
::attribute name
::method init
    use arg name
    self~name = name
    return .nil
::method speak
    return "..."
::method describe
    return self~name || " says " || self~speak()

::class Dog subclass Animal
::attribute tricks
::method init
    use arg name, tricks
    self~init:super(name)
    self~tricks = tricks
    return .nil
::method speak
    return "woof"

::options digits 30
