/* Generated from Plan42 by plan42c.py: ooRexx target */
/* Module: PyLists */
/* Python module converted into a Plan42 program specification. */
signal on syntax name p42_syntax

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

/* Python function `main` converted to a Plan42 routine. */
sq = squares_of(5)
say p42_str(sq)
say p42_str(summary(sq))
words_ = .array~of("alpha", "beta")
call p42_setindex words_, 1, "gamma"
do w over p42_iter(words_)
    say p42_str(w)
end
say p42_bool(p42_in("amm", "gamma"))
say p42_str(p42_strslice("cat", 1, ''))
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

::routine p42_list
    use arg l, what
    if l == .nil then call p42_raise 'TypeError', what 'needs a list, got nil'
    if \l~isA(.Array) then call p42_raise 'TypeError', what 'needs a list'
    return l

::routine p42_l_append
    use arg l, x
    call p42_list l, 'append'
    l~append(x)
    return .nil

::routine squares_of
    use arg n
    /* Python function `squares_of` converted to a Plan42 routine. */
    squares = .array~new
    do x = 0 to (n) - 1 by 1
        __p42_discard = p42_l_append(squares, (x * x))
    end
    return squares

::routine summary
    use arg items
    /* Python function `summary` converted to a Plan42 routine. */
    first = p42_index(items, 0)
    last = p42_index(items, -1)
    middle = p42_slice(items, 1, -1)
    return p42_str(first) || ".." || p42_str(last) || " middle=" || p42_str(middle) || " count=" || p42_str(p42_len(items))

::options digits 30
