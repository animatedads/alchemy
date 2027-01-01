#!/usr/bin/env bash
# Generated from Plan42 by plan42c.py (Bash backend, dev10)
set -uo pipefail

# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_BEGIN
# H4sIAAAAAAAC/8VVUU/CMBD+K02fiQGCPPCmhgeDEWP0yRhyrGVr6Hqzu6GG7L97nQMBmaJGfdrt
# +t31u9537VIqnUfeZGTQyYG8suB6XdE56g8EiNPr4clIgFNsn40vb84vb4eCEiARoyBkr0XMBBaU
# G6VDwMX4bCQyyHOGeSziRBiSLZmiKqzm/ItOfzK1GM3zSQjNec0hU5CDu6WconquDAdpABMSWEZg
# xj9KRxa85t8F2IKXl69+a0j7Clb722XZ2sj13qjCInRkHOPL+1b4USGh1TMK33p/s9p7AV6Wta0f
# 2OtNnFAzhU65QpuZ3GJTOadew/xXNu41blxnzleZrYbF7xTf3eVQ2SwJEztGEfhY00Z31+3cIbDV
# /U0SoNQBLWAZhOp2667E94+0XlnNPKYfKbhOOUM/8eDioHrC5oB+2aqohK6F0vRT5g+hzIObFVSF
# 1FD303FrOFX3wYm6H53m3llfFf652g/hwrfXV2R/yJC0/3hI9pa3OSC0MyDNF8PeI7L0ec3H65of
# E8OvwXeU+kY4BbNmwi8NX+ZBrBl4SMNrch+geaYjXubXTJYvKvsnC+oGAAA=
# PLAN42_EMBEDDED_SPEC_GZIP_BASE64_END

# Plan42 Bash runtime (dev10).  Results travel in __p42_ret; no subshells.
__p42_ret=None
p42_unresolved() {
    printf 'Plan42 unresolved Bash implementation: %s\n' "$1"
    exit 99
}
p42_raise() {
    printf 'Plan42 raised %s: %s\n' "$1" "${2-}" >&2
    exit 98
}
p42_int() {
    if [[ "$1" =~ ^[+-]?[0-9]+$ ]]; then __p42_ret=$(( 10#${1#[+-]} )); [[ "$1" == -* ]] && __p42_ret=$(( -__p42_ret )); return 0; fi
    p42_raise ValueError "invalid literal for int(): '$1'"
}
p42_add() {
    local int='^[+-]?[0-9]+$' num='^[+-]?[0-9]*\.[0-9]+$'
    if [[ "$1" =~ $int && "$2" =~ $int ]]; then __p42_ret=$(( 10#${1#[+-]} * ${1%%[0-9]*}1 + 10#${2#[+-]} * ${2%%[0-9]*}1 )); return 0; fi
    if [[ "$1" =~ $num || "$2" =~ $num ]]; then p42_unresolved 'float arithmetic: Bash arithmetic is integer only'; fi
    if [[ "$1" =~ $int || "$2" =~ $int ]]; then p42_raise TypeError "can only concatenate str (not \"int\") to str"; fi
    __p42_ret="$1$2"
}
p42_truthy() {
    case "$1" in ""|0|False|None|0.0) return 1 ;; esac
    return 0
}
p42_in_words() {
    local needle="$1"; shift
    local w
    for w in "$@"; do [[ "$w" == "$needle" ]] && return 0; done
    return 1
}
p42_floordiv() {
    (( $2 != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"
    local q=$(( $1 / $2 ))
    if (( ($1 % $2 != 0) && (($1 < 0) != ($2 < 0)) )); then q=$(( q - 1 )); fi
    __p42_ret=$q
}
p42_mod() {
    (( $2 != 0 )) || p42_raise ZeroDivisionError "integer division or modulo by zero"
    local r=$(( $1 % $2 ))
    if (( r != 0 && ((r < 0) != ($2 < 0)) )); then r=$(( r + $2 )); fi
    __p42_ret=$r
}
p42_str_index() {
    local s="$1" i="$2" n=${#1}
    p42_int "$i"; i=$__p42_ret
    (( i < 0 )) && i=$(( n + i ))
    (( i >= 0 && i < n )) || p42_raise IndexError "string index out of range"
    __p42_ret="${s:i:1}"
}
p42_str_slice() {
    local s="$1" lo="${2-}" hi="${3-}" n=${#1}
    [[ -z "$lo" || "$lo" == None ]] && lo=0
    [[ -z "$hi" || "$hi" == None ]] && hi=$n
    (( lo < 0 )) && lo=$(( n + lo )); (( lo < 0 )) && lo=0
    (( hi < 0 )) && hi=$(( n + hi )); (( hi > n )) && hi=$n
    if (( hi <= lo )); then __p42_ret=""; else __p42_ret="${s:lo:hi-lo}"; fi
}

main() {
    local total i n
    __p42_ret=None
    total=0
    local __p42_t1="$((0))"
    local __p42_t2="$((6))"
    for (( i=${__p42_t1}; i<${__p42_t2}; i+=1 )); do
        p42_unresolved 'block: no Bash form'
        total="$(((${total} + 1)))"
    done
    printf '%s\n' "${total}"
    n=0
    while (( ${n} < 5 )); do
        n="$(((${n} + 1)))"
        p42_unresolved 'block: no Bash form'
    done
    printf '%s\n' "${total}"
    return 0
}

main "$@"
exit 0
