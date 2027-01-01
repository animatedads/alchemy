/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v14_pointers */
/* Plan42 1.4: pointers as places (variables, list items, record fields), pointer offset and difference, records with value copy, a routine as a value */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/8VZ246bOhT9FYunHimtJmk67cnj+YK+V6PIgMm4NcaxzYRMxL/X5hYDtoEkp30Y
   DeDL3mvtq51LECMRccwkzmiwC74TSLcbsP603QGWYSoRFwAKwAiMkAAf3iDHMCRIrADBQgIsUaqe
   OYoyHoMEIxKLf1btUpAliUASQBqDGCcJ4ohGqJ0uwAnLV/AGSY5AlLHzCkDAs1xiirRMWA8FqyDN
   4pwgpd7bertv1VLfaaa0D3Y/LkEtuXqkMNVTCzUuz0w/qvlBuepGzoORl1U78l1vrUYzpl6E5HlU
   LxzvrvSniF83qlfquVGWq6fdpttUwoNwSvwvKyzywiw+m9I6nWIUEcg1JTU1u0v7naNEfWWS62/N
   MtguU1YLylLvXL1CIfCBap0gPyC5bJd5osOHiA6doofE1BOuvIoTZO1Y41J6d8hhqu1YgQqDlx7Z
   NyjInAoSlCxeXCsQx+o7x4fX63qiwoxDcjX7ujTBhnnqBcsGQFvyMlnt6fWskein0gglAoXXN6vw
   NyDTHuTmWbGyb2ZOUDTDXB2qkSVsqE01bMTPMpzHu6upFjpcVl3OiPKCKKOxBSizgSTSxGixYs8X
   T69YpV0NDxWMzyGRI5lzamY4kad7XSr8DqqmD5y0lThAZfWgNCfTMbMp3UrKE46QT0NqD6Ficfis
   y0ElWrZ8U5rWUF4mjFiIY+02vdw11LMx7/SK8yizVm8RJBXVDUVNom2JrfQaK6j+O3XRadgptXlJ
   Mp5C7UCq2VCNiNQzL7AEl7DsRCuFWN4r82yK3Pl8WTm3hpmTpypHT/D04E0dfDvoonkqPIxVjd7V
   18Z+/dR51dhpPWOfPWPbpw56lUEW+j6mMSp8hUztHf40c4tBgUlWvVHpUdQTH236czN/vMVRJ8Ct
   F4O7sUU7+rvDsS+se1Z8NAwnyXxWm+JKutN1+ejOGB72uDXfGdo7qiB39VH6lGWp8McpOaOya2ci
   EGq/+jA44trSifwPxLbJ7mhBOWITEYH2c6G1B1Tpxld7WrKIMQawABrYDL58nRvtQ66/YXKlpNGr
   2eN9Kqk0a+cDeddAqlWzgbzbgCzDAT04+iXAljzcjqeVVn2vGJ76KToFZosWeuQPCi20odX3GoE3
   uZplupfqQuspRUqOw1xW/jmRa/8tZ/ViPaFwUmh4l9J39nTwjqZuwXWI2Y7W8HzHQWg/yC+w1NfS
   0ridbzCOi7fi3mZ4kR6+EzH0RFDoj6AZBZUVU5WuFVVMJxYjRxj3dF2GWBzQ3aXhIGSKeWZd4lBf
   vBou7rqaO8zb9O5aswmdv/XybrGZn3ntmtyRep2W2jzeVM9/xFSbx9rq8w2l5ZHuH/4580V/MWLi
   v+cCMwo1uETqL7YW7M41QqxN9O15/7z9SDDNi48Hmuvb97PUv91s218/8Duqy4/5m40reyee3GC7
   0ktyGu11vfBcIdiOqroCqBM9MjdO7MfPt+yX9czQrEohpp4Lxhc9VTCknC1QP74F5W9nGlG6mRsA
   AA==
   PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END */

/* Plan42 struct/record declaration: Point */
/* Plan42 struct/record declaration: Box */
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

swap:
    procedure
    parse arg a, b
    t = p42_unresolved_impl("expr:deref")
    call p42_unresolved_impl 'assignment to deref'
    call p42_unresolved_impl 'assignment to deref'
    return ''

bump:
    procedure
    parse arg p
    call p42_unresolved_impl 'assignment to deref'
    return ''

sum_list:
    procedure
    parse arg p, n
    total = 0
    last = p42_unresolved_impl("expr:ptr_offset")
    do while p42_cmp(p, 'lt', last)
        total = p42_add(total, p42_unresolved_impl("expr:deref"))
        p = p42_unresolved_impl("expr:ptr_offset")
    end
    return total

twice:
    procedure
    parse arg n
    return (n * 2)

main:
    procedure
    x = 1
    y = 2
    call swap p42_unresolved_impl("expr:addr_of"), p42_unresolved_impl("expr:addr_of")
    say (x) || " " || (y)
    p = p42_unresolved_impl("expr:addr_of")
    call bump p
    call bump p
    say x
    nums = p42_unresolved_impl("expr:list")
    say sum_list(p42_unresolved_impl("expr:addr_of"), 4)
    q = p42_unresolved_impl("expr:addr_of")
    call p42_unresolved_impl 'assignment to deref'
    say p42_index(nums, 1)
    r = p42_unresolved_impl("expr:ptr_offset")
    say p42_unresolved_impl("expr:deref")
    say p42_unresolved_impl("expr:ptr_diff")
    if p42_cmp(p42_unresolved_impl("expr:ptr_offset"), 'eq', r) then do
        say "same place"
    end
    else do
        say "different place"
    end
    if (p \== '') then do
        say "p is set"
    end
    z = ''
    if (z == '') then do
        say "z is nil"
    end
    a = p42_unresolved_impl("expr:new")
    b = p42_unresolved_impl("expr:copy")
    call p42_unresolved_impl 'assignment to attribute'
    say (p42_unresolved_impl("expr:attribute")) || " " || (p42_unresolved_impl("expr:attribute"))
    pa = p42_unresolved_impl("expr:addr_of")
    call p42_unresolved_impl 'assignment to attribute'
    say p42_unresolved_impl("expr:attribute")
    px = p42_unresolved_impl("expr:addr_of")
    a = p42_unresolved_impl("expr:copy")
    say p42_unresolved_impl("expr:deref")
    bx = p42_unresolved_impl("expr:new")
    call p42_unresolved_impl 'assignment to attribute'
    call p42_unresolved_impl 'assignment to index'
    bx2 = p42_unresolved_impl("expr:copy")
    call p42_unresolved_impl 'assignment to attribute'
    call p42_unresolved_impl 'assignment to index'
    say (p42_unresolved_impl("expr:attribute")) || " " || (p42_unresolved_impl("expr:attribute")) || " " || (p42_index(p42_unresolved_impl("expr:attribute"), 1)) || " " || (p42_index(p42_unresolved_impl("expr:attribute"), 1))
    say p42_unresolved_impl("expr:sizeof")
    f = p42_unresolved_impl("expr:func_ref")
    say p42_unresolved_impl("expr:invoke")
    return ''
