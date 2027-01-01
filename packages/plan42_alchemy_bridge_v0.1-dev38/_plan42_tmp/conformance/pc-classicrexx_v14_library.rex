/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v14_library */
/* Plan42 1.4: the library table (text, list, dictionary, number) through impl_use, and the same functions reached by METHOD nodes */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/81abW/iOBD+K1Y+3UksKrTbXvut0q20H3Zv78NJd1JbVU48EHeNHdkOpUX893MC
   FKjiiQmGrSoV8Ns8M+OXecaeJwxMpnlhuZLJTfK3oPJiSAb9ixticyCCp5rqF2JpKoD8ZmFme67Q
   uP+MZ1UnV9sjspykoH93XbQqxznhk0I8lgZ6hEpWD2ToBMiolHUfQzTQLAdG0hfy/cs/X3/8SaRy
   SJJeMlGsFOCgTAcXjyvxrnhZfXM3T1LFXuov0g3p2lWdVOG+MMgE1eB+TqkoXdV8WS64BU3Fpjwh
   5CsIoXrkX6UFIyRZLHrzBGaFrjpRPTb15+ZHg7Qp1cniobcuLzSMQGtgfWM1l+P6o1g3XtujErQs
   GSk9odbVW3B11FZj3M3p4iFZt1ClLUqbxEcmPi40fTxod97ZMJvlfDaru/hadPF0d0Df+X/AcBeq
   Z9CnFVkWRVyR+Zdv336gIjNacEsFf4WYcmkv7fUyzN093N2F6xETECH2WRFCnpVmhtxbkoMGcloM
   SsK9dDDutfvINbhf7QAEl2BiovhUt3bFE9yDmPNSrDKrlVpVGouq+KS4jKlcSqX7w9BRidXe/oVv
   neA2xAxOi1hSfJqMuGSnRTT7YHhaDJSpUgYt5LeoZw3NI89Yqq0hz9zmJK0n1O5QDkumnBGiKJe2
   aLcEU2HxqshHe6kHkq2Uk8dWrm1uV1B8qoEw8BiqE1NgXPhriRsR1a2LwRgfc2sOsdTwbHiJGoKb
   WkgsFwuwruggyDTNBi2QqShyerDrKq8pKV4IAnrbBsEH4cUQmZqXmGqvIy7E/nvc+8jda1kE1wUa
   sj6VpnGOpBHk+ldxHz80m0G10o27eXoY57hFYblAMOIpdX2FnkB5UFS/6u6IPsa320K3z35Pnfur
   BmfvorZG5RsQ1nTTP2yjWSoJferIDhIp1LJjgfBWXfnxcWlA23B8Xljtc8rX1YvNKG2h2/ztJOtj
   WkHD1J0H8DHBFaqI6h/vFD6LhuEI5gmgmufYftXOJGtFXcr0RHvJFTYdJ2r6a2cjbknfPsdgdpqp
   iqAIJmlBydA9drdy0h4w7T3qpDmtkR04Kp3tF0e5MIq4KIrMs0WQQ1uzQgWg/k1ui0IA1mDEx0no
   oj7gkGtTBIkIhhG2o9XBxGImHah0N0S6hCDO1qb/GeKiNvIRYgAHNhZVpULE03twbL2baeHefBdT
   etuIKxQMoQsgHQdZXev9hBfM0pW0lmu9Qc0L8HHSgHGGizdVqjtOnG6wsNOlUqDJM5WA/hjsIWdc
   KITXVzTd5a4A4mGMgbUTlozWhN6qOheqj2HHbO8ookZtwDIY0VKcxNkYyOvro6HE4XqlukXbcJF0
   jNO3I8DacieCGHFnOZDo7QHBXznGN5bYEMPPlNeQs+Dy/WHgVaQsWBXZtlKsVW+rLBV7P105W+zE
   J3UjagwfVzG9u22ptsbN2G+DCRjZLVq3I3ub11FW2VPzcb7dfLrTtDaI4xA3nRfTMhLyGcqRhcfq
   dVCNX1fjJz+r78lDA0H1anJgovvT50b4jsXkfZqarnns806JwKEfSxCZ2x/LAJF4VKIX6J1hH/HP
   SCilu3po2Ed0z4CLruYeIORt8Idf5jhjUe29krKzBpFMfkDiPeQmfpNQT5+2lu8Oiu3lOwGbKxaQ
   JPMIf/mFwjEC+7yNa5PFj4zLO9BG9vp1y1Ky/yFUs2j/wbyR8PZGCRVBSUpItr8cjOFtMKyYwo55
   WYBpO8iVqoDATHhEVF7rv/l+bykC5EGvKbftv0k7x5nhbf23UhGrphO6OSHd22Trnqy5nwXVdLm9
   VU1NAW4HT9yj52TxPy70PH4RLQAA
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
    s = "  Hello, World  "
    say "[" || (p42_unresolved_impl("preferred.string.strip", s)) || "]"
    say "[" || (p42_unresolved_impl("preferred.string.lstrip", s)) || "]"
    say "[" || (p42_unresolved_impl("preferred.string.rstrip", s)) || "]"
    say p42_unresolved_impl("preferred.string.strip", "xxhixx", "x")
    say p42_unresolved_impl("preferred.string.lower", "MiXed")
    say p42_unresolved_impl("preferred.string.upper", "MiXed")
    say p42_unresolved_impl("preferred.string.capitalize", "hELLO")
    say p42_unresolved_impl("preferred.string.split", "a,b,,c", ",")
    say p42_unresolved_impl("preferred.string.split", "  two   words 	 here ")
    say p42_unresolved_impl("preferred.string.splitlines", ("one" || '0a'x || "two" || '0d'x || '0a'x || "three" || '0a'x))
    say p42_unresolved_impl("preferred.string.join", "-", p42_unresolved_impl("expr:list"))
    say p42_unresolved_impl("preferred.string.replace", "banana", "an", "AN")
    say p42_unresolved_impl("preferred.string.find", "banana", "nan")
    say p42_unresolved_impl("preferred.string.find", "banana", "x")
    say p42_unresolved_impl("preferred.string.count", "banana", "an")
    if p42_truthy(p42_unresolved_impl("preferred.string.startswith", "banana", "ban")) then do
        say "starts with ban"
    end
    if p42_truthy(p42_unresolved_impl("preferred.string.endswith", "banana", "nan")) then do
        say "ends with nan"
    end
    else do
        say "does not end with nan"
    end
    if p42_truthy(p42_unresolved_impl("preferred.string.isdigit", "2026")) then do
        say "digits"
    end
    if p42_truthy(p42_unresolved_impl("preferred.string.isalpha", "abc1")) then do
        say "letters"
    end
    else do
        say "not only letters"
    end
    say p42_unresolved_impl("preferred.string.zfill", "-42", 6)
    say "[" || (p42_unresolved_impl("preferred.string.ljust", "ab", 4)) || "][" || (p42_unresolved_impl("preferred.string.rjust", "ab", 4, ".")) || "]"
    say p42_unresolved_impl("preferred.string.ord", "A")
    say p42_unresolved_impl("preferred.string.chr", 97)
    nums = p42_unresolved_impl("expr:list")
    __p42_discard = p42_unresolved_impl("preferred.list.append", nums, 1)
    __p42_discard = p42_unresolved_impl("preferred.list.insert", nums, 1, 7)
    say nums
    say p42_unresolved_impl("preferred.list.sorted", nums)
    __p42_discard = p42_unresolved_impl("preferred.list.sort", nums)
    say nums
    __p42_discard = p42_unresolved_impl("preferred.list.reverse", nums)
    say nums
    say p42_unresolved_impl("preferred.list.pop", nums)
    say p42_unresolved_impl("preferred.list.pop", nums, 0)
    say nums
    __p42_discard = p42_unresolved_impl("preferred.list.extend", nums, p42_unresolved_impl("expr:list"))
    __p42_discard = p42_unresolved_impl("preferred.list.remove", nums, 7)
    say nums
    say p42_unresolved_impl("preferred.list.index", nums, 3)
    say p42_unresolved_impl("preferred.list.count", nums, 3)
    say (p42_unresolved_impl("preferred.list.sum", nums)) || " " || (p42_unresolved_impl("preferred.list.min", nums)) || " " || (p42_unresolved_impl("preferred.list.max", nums))
    say p42_unresolved_impl("preferred.list.sorted", p42_unresolved_impl("expr:list"))
    say p42_unresolved_impl("preferred.list.reversed", p42_unresolved_impl("expr:list"))
    if p42_truthy(p42_unresolved_impl("preferred.list.any", p42_unresolved_impl("expr:list"))) then do
        say "any true"
    end
    if p42_truthy(p42_unresolved_impl("preferred.list.all", p42_unresolved_impl("expr:list"))) then do
        say "all true"
    end
    else do
        say "not all true"
    end
    d = p42_unresolved_impl("expr:dict")
    say p42_unresolved_impl("preferred.dict.get", d, "a")
    say p42_unresolved_impl("preferred.dict.get", d, "zz", "none")
    say ('' || p42_unresolved_impl("preferred.dict.get", d, "zz"))
    say p42_unresolved_impl("preferred.dict.setdefault", d, "c", 3)
    say p42_unresolved_impl("preferred.dict.setdefault", d, "c", 99)
    say p42_unresolved_impl("preferred.list.sorted", p42_unresolved_impl("preferred.dict.keys", d))
    say p42_unresolved_impl("preferred.list.sorted", p42_unresolved_impl("preferred.dict.values", d))
    say p42_unresolved_impl("preferred.dict.pop", d, "a")
    say p42_unresolved_impl("preferred.dict.pop", d, "a", "gone")
    __p42_discard = p42_unresolved_impl("preferred.dict.update", d, p42_unresolved_impl("expr:dict"))
    total = 0
    __p42_words_1 = p42_unresolved_impl("preferred.dict.items", d)
    do __p42_i_1 = 1 to words(__p42_words_1)
        item = word(__p42_words_1, __p42_i_1)
        total = p42_add(total, v)
    end
    say total
    say (p42_unresolved_impl("preferred.math.abs", -5)) || " " || (p42_unresolved_impl("preferred.math.min", 3, 1, 2)) || " " || (p42_unresolved_impl("preferred.math.max", 3, 11))
    say (p42_unresolved_impl("preferred.math.floor", -2.5)) || " " || (p42_unresolved_impl("preferred.math.ceil", 2.1)) || " " || (p42_unresolved_impl("preferred.math.gcd", 12, 18))
    items = p42_unresolved_impl("expr:list")
    __p42_discard = p42_method(items, "append", "x", '')
    __p42_discard = p42_method(items, "append", "y", '')
    __p42_discard = p42_method(items, "insert", 0, "w")
    say p42_method(",", "join", items, '')
    say p42_method("a b  c", "split", '', '')
    say p42_method(d, "get", "b", '')
    say p42_method(d, "get", "nope", 0)
    say p42_len(p42_method(d, "items", '', ''))
    __p42_discard = p42_method(items, "remove", "x", '')
    say items
    return ''
