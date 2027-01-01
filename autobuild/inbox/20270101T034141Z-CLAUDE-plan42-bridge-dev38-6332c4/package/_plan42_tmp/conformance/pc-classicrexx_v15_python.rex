/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v15_python */
/* Plan42 1.5, python3 only: SPREAD in arguments and displays, parameters that take the rest of the arguments, SLICE_STEP, RAISE_VALUE with a cause */
signal on syntax name p42_syntax
numeric digits 30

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

total:
    procedure
    parse arg first, rest
    call p42_unresolved_impl "variadic parameter: rest"
    t = first
    __p42_words_1 = rest
    do __p42_i_1 = 1 to words(__p42_words_1)
        x = word(__p42_words_1, __p42_i_1)
        t = p42_add(t, x)
    end
    return t

label:
    procedure
    parse arg name, sep, options
    if arg(2, 'O') then sep = "-"
    call p42_unresolved_impl "variadic parameter: options"
    return name || sep || ('' || p42_len(options))

main:
    procedure
    xs = p42_unresolved_impl("expr:list")
    say total(p42_unresolved_impl("expr:spread"))
    say total(100, p42_unresolved_impl("expr:spread"), 3)
    say p42_unresolved_impl('keyword arguments: label')
    say p42_unresolved_impl("expr:list")
    say p42_unresolved_impl("expr:slice_step")
    say p42_unresolved_impl("expr:slice_step")
    say p42_unresolved_impl("expr:slice_step")
    signal on syntax name p42_try_catch_1
    call p42_unresolved_impl 'unsupported Plan42 op: raise_value'
    signal off syntax
    signal p42_try_end_3
    p42_try_catch_1:
        signal off syntax
        e = condition('O')
        say p42_index(p42_unresolved_impl("expr:attribute"), 1)
        signal p42_try_end_3
    p42_try_end_3:
        nop
    return ''
