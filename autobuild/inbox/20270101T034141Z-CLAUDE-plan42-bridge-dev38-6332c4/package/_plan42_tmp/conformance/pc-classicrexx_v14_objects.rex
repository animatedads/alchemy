/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v14_objects */
/* Plan42 1.4: instance test, dynamic attributes, class of a value, call to the parent class's method, unpacking, for_each over several variables */
signal on syntax name p42_syntax
numeric digits 30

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
    d = p42_unresolved_impl("expr:new")
    plain = p42_unresolved_impl("expr:new")
    say p42_method(d, "describe", '', '')
    say p42_method(plain, "describe", '', '')
    if p42_truthy(p42_unresolved_impl("expr:is_instance")) then do
        say "dog is an animal"
    end
    if p42_truthy(p42_unresolved_impl("expr:is_instance")) then do
        say "animal is a dog"
    end
    else do
        say "animal is not a dog"
    end
    if p42_truthy(p42_unresolved_impl("expr:is_instance")) then do
        say "one of two classes"
    end
    if p42_truthy(p42_unresolved_impl("expr:has_attr")) then do
        say "has tricks"
    end
    if p42_truthy(p42_unresolved_impl("expr:has_attr")) then do
        say "has wings"
    end
    else do
        say "no wings"
    end
    say p42_unresolved_impl("expr:get_attr")
    say p42_unresolved_impl("expr:get_attr")
    call p42_unresolved_impl 'unsupported Plan42 op: set_attr'
    say p42_unresolved_impl("expr:attribute")
    if (p42_unresolved_impl("expr:type_of") == Dog) then do
        say "type is Dog"
    end
    else do
        say "type is not Dog"
    end
    if (p42_unresolved_impl("expr:type_of") == Animal) then do
        say "type is Animal"
    end
    else do
        say "type is not Animal"
    end
    call p42_unresolved_impl 'unsupported Plan42 op: unpack'
    say p42_add(first, second)
    call p42_unresolved_impl 'unsupported Plan42 op: unpack'
    say (first) || " " || (second)
    __p42_words_1 = p42_unresolved_impl("preferred.list.enumerate", p42_unresolved_impl("expr:list"))
    do __p42_i_1 = 1 to words(__p42_words_1)
        item = word(__p42_words_1, __p42_i_1)
        say (i) || " " || (w)
    end
    __p42_words_2 = p42_unresolved_impl("preferred.list.zip", p42_unresolved_impl("expr:list"), p42_unresolved_impl("expr:list"))
    do __p42_i_2 = 1 to words(__p42_words_2)
        item = word(__p42_words_2, __p42_i_2)
        say (n) || "=" || (w)
    end
    return ''
