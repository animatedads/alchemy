/* Generated from Plan42 by plan42c.py: Classic Rexx / Regina target */
/* Module: PyLists */
/* Python module converted into a Plan42 program specification. */
signal on syntax name p42_syntax
numeric digits 30

/* PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
   H4sIAAAAAAAC/81Y247iOBD9lchPvRLLkIRwW+0f7MO8t1oZkziQbcfO2MkwCOXft8q5OekGuoEZ
   7RPYsavOOS6Xyz6RSIofTOlUilAXtNBkcyJplvNwy2X0Cs3ZhOhClVFRKspDIWMGnR70lkKXeS5V
   weKQ/cwV02ilnmF/Q7MsY6KoPx2oEqnYQeP5pZoQMBepNC9gKtmQr8diL4WTybjkzKmxgQ0nFYV0
   qPOVUzH3nFzJnaKZo3MWpUkaUZw9JRMCTtQRzGQ0FdCszRiz/6Qa/E9Ig//5RLYyPpo/iB1ZyxxG
   8rRgwBNG/qC8ZA1IQTM0o7+XFGjCRzM2ZhGHNjRzAzsExWhN5AS68lAmiWYF2cwRWRzaXe6i7uOp
   YEKaId1fcFhQtcNhlssGzwWc1eQdVmAI+faGToSzBE3/bHlkJdpR6W5fd1cvHWNY1YQpxeIpBwGn
   NM8BdDvPhEmpGamaDuPzqhqrt2p466Eai16NRYVwEiWz89xnLYBEqlBRsbttTS6gCHBN4JcI41XV
   Ok1amceRoRjsFnFbYKyGIJY9iGXVMe4cojjbUsMIrcO8VLnUrN9HSSki9Ot8a8aDm2/WtrI3lZJl
   AWZwGw3DHeZ0vOoxSIzCBjSBJchLy9PEmz6KiGwSyjXD3R1JRQupzHaHtoRvouS8sRBSIWRhtMHM
   AwRr6XQ7Sqc7QaGHmf2WOD2mJ/EHBt4VhWefUth/fw/BbM6iJkVB8GW40K/s+IGITEXMMFJaTZNU
   6eIRCcSbDVm4bk/Dde0U0rrsEsj9dPrIv8Xan+45dTj9ReJ4ljieLU7j8Q5t3rCxxbmct8zM7b+W
   JzNO8zRC3phwLnjtZcvSOObsIcLNR8L5lnC+LVzns5Pul3K1Ra2PtBMJE9cK7zDx+vUME9/GGCZz
   nNAk6wEAzgQuWXd+ZBTnw4icQ9kCfSdwU02n8ONVTm3xb2j4FeTRUhT4f151R+AdmX8x1t6qCdx5
   ZSn9vxTgwydRmWVUHT9xDNUTLp1BNaHfeg7VoJ6M5xsPoosLPrtYzp3bKgGugvkUUW6qukatwWlu
   V7QPyRreiMjKIrIalrPkTRzfS2ZQhrV0YGReFrdVYP6Izdpis34nE2FxTc5DbcK3uh/ZWGc85vr/
   A2RnLgmE8nxPoWPLCkqsq81BqvghF5txEe1ZdYk3qEtal9cuNmPM12mSHQXNyYjds/vSEqQa9/Nj
   1sAqLTy7tBjVEi3bi7XE28Loijgt03dyBTl8di+srl9TPStFeXOT81ObHabDxjVCDVsodnThJY3R
   aP+Qe/MAkF+1l7MDOVeiXo+ZmsPZcTCM9Mv0kG29HHEKLE7BLfXkWfCAqUNcl16PwD+qtj3r4uwt
   PlwY4KPNx6uC5onnXEnwO2sBhPJ0Yw1wSTt3abTTslRRczlp3+pw+bpHOeewZ4o5oKtOt5z95dQw
   HHyfcYA039LotRmk2PcyhfccYniDDXiKa3klKdSCtboFg+eyLxBtogB0X/JjiO8/eppjGQZLsivp
   zrwPGU9+HzbmBS6EzyomG0AIeus99YIFDA6CeEaXzFtEs9kiXq1itgiC9dYPaLD2/Wi19dcsDmZu
   sPTodrVmQRL5vusG0Yq6fsICVBif/MCUO52T6j9CGUFZvRQAAA==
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

squares_of:
    procedure
    parse arg n
    /* Python function `squares_of` converted to a Plan42 routine. */
    squares = ""
    do x = 0 to (n) - 1 by 1
        __p42_discard = p42_unresolved_impl("preferred.list.append", squares, (x * x))
    end
    return squares

summary:
    procedure
    parse arg items
    /* Python function `summary` converted to a Plan42 routine. */
    first = p42_index(items, 0)
    last = p42_index(items, -1)
    middle = p42_slice(items, 1, -1)
    return (first) || ".." || (last) || " middle=" || (middle) || " count=" || (p42_len(items))

main:
    procedure
    /* Python function `main` converted to a Plan42 routine. */
    sq = squares_of(5)
    say sq
    say summary(sq)
    words_ = "alpha beta"
    call p42_unresolved_impl 'assignment to index'
    __p42_words_1 = words_
    do __p42_i_1 = 1 to words(__p42_words_1)
        w = word(__p42_words_1, __p42_i_1)
        say w
    end
    say p42_in("amm", "gamma")
    say p42_strslice("cat", 1, '')
    return ''
