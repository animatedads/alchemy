/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v15_memory */
/* Plan42 1.5: ALLOC of records and of numbers, a linked list built and walked through pointers, FREE (also of nil) */
signal on syntax name p42_syntax
numeric digits 30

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

/* Plan42 struct/record declaration: Node */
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

push_:
    procedure
    parse arg head, value_
    n = p42_unresolved_impl("expr:alloc")
    call p42_unresolved_impl 'assignment to attribute'
    call p42_unresolved_impl 'assignment to attribute'
    return n

main:
    procedure
    head = ''
    do i = 1 to (4) - 1 by 1
        head = push_(head, (i * 10))
    end
    total = 0
    p = head
    do while (p \== '')
        total = p42_add(total, p42_unresolved_impl("expr:attribute"))
        p = p42_unresolved_impl("expr:attribute")
    end
    say (total) || " " || (p42_unresolved_impl("expr:attribute"))
    cells = p42_unresolved_impl("expr:alloc")
    call p42_unresolved_impl 'assignment to deref'
    say (p42_unresolved_impl("expr:deref")) || " " || (p42_unresolved_impl("expr:deref"))
    last = p42_unresolved_impl("expr:ptr_offset")
    call p42_unresolved_impl 'assignment to deref'
    say p42_unresolved_impl("expr:ptr_diff")
    do while (head \== '')
        rest = p42_unresolved_impl("expr:attribute")
        call p42_unresolved_impl 'unsupported Plan42 op: free'
        head = rest
    end
    call p42_unresolved_impl 'unsupported Plan42 op: free'
    call p42_unresolved_impl 'unsupported Plan42 op: free'
    if (head == '') then do
        say "released"
    end
    return ''
