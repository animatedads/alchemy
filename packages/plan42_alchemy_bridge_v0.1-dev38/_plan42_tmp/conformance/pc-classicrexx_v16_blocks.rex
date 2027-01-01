/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: v16_blocks */
/* Plan42 1.6: BLOCK and LEAVE -- directly, from two loops deep, from a block inside, of the same name, and with a RETURN through a block */
signal on syntax name p42_syntax
numeric digits 30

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

size:
    procedure
    parse arg x
    do p42_blk_q = 1 to 1
        if (x > 2) then do
            return "big"
        end
        if (x > 1) then do
            leave p42_blk_q
        end
        return "small"
    end
    return "mid"

main:
    procedure
    total = 0
    do p42_blk_a = 1 to 1
        total = p42_add(total, 1)
        leave p42_blk_a
        total = p42_add(total, 100)
    end
    say total
    do p42_blk_b = 1 to 1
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
    say total
    do p42_blk_outer = 1 to 1
        do p42_blk_inner = 1 to 1
            total = p42_add(total, 1)
            leave p42_blk_outer
        end
        total = p42_add(total, 500)
    end
    say total
    do p42_blk_outer = 1 to 1
        do p42_blk_inner = 1 to 1
            leave p42_blk_inner
            total = p42_add(total, 500)
        end
        total = p42_add(total, 2)
    end
    say total
    say size(3)
    say size(2)
    say size(1)
    do p42_blk_r = 1 to 1
        do p42_blk_r = 1 to 1
            leave p42_blk_r
            say "not reached"
        end
        say "inner left"
    end
    return ''
